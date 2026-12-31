import Foundation
import Combine

/// 记录存储。优先写入 App Group 容器，容器不可用时回退到沙盒，再把快照塞进 UserDefaults 供小组件读取。
public final class LitterStore: ObservableObject {
    public static let appGroup = "group.com.catlitter.shared"
    public static let snapshotKey = "catlitter.snapshot"
    public static let settingsKey = "catlitter.settings"

    @Published public private(set) var records: [CatLitterRecord] = []
    @Published public private(set) var statistics: LitterStatistics = .empty
    @Published public var reminderIntervalHours: Double {
        didSet {
            if reminderIntervalHours < 1 { reminderIntervalHours = 1 }
            if reminderIntervalHours > 72 { reminderIntervalHours = 72 }
            guard reminderIntervalHours != oldValue else { return }
            persistSettings()
            LitterNotificationScheduler.shared.reschedule(store: self)
        }
    }

    private let calendar: Calendar
    private let queue = DispatchQueue(label: "com.catlitter.store", qos: .utility)

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
        let defaults = UserDefaults(suiteName: LitterStore.appGroup) ?? .standard
        let stored = defaults.double(forKey: "catlitter.intervalHours")
        self.reminderIntervalHours = stored > 0 ? stored : 24
        load()
    }

    // MARK: - 路径

    public var containerDirectory: URL {
        if let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup) {
            return shared
        }
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base
    }

    public var recordsURL: URL {
        containerDirectory.appendingPathComponent("catlitter-records.json")
    }

    private var defaults: UserDefaults {
        UserDefaults(suiteName: LitterStore.appGroup) ?? .standard
    }

    // MARK: - 读写

    public func load() {
        let url = recordsURL
        var loaded: [CatLitterRecord] = []
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            loaded = decoded
        } else if let data = defaults.data(forKey: LitterStore.snapshotKey),
                  let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            loaded = decoded
        }
        records = loaded.sorted { $0.date > $1.date }
        statistics = LitterStatistics.make(from: records, calendar: calendar)
    }

    private func persist() {
        let snapshot = records
        let url = recordsURL
        let defaults = self.defaults
        queue.async {
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            try? data.write(to: url, options: .atomic)
            defaults.set(data, forKey: LitterStore.snapshotKey)
        }
    }

    private func persistSettings() {
        defaults.set(reminderIntervalHours, forKey: "catlitter.intervalHours")
    }

    // MARK: - 变更

    public func add(date: Date = Date(), note: String = "") {
        records.insert(CatLitterRecord(date: date, note: note), at: 0)
        records.sort { $0.date > $1.date }
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
    }

    public func delete(_ record: CatLitterRecord) {
        records.removeAll { $0.id == record.id }
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
    }

    public func delete(at offsets: IndexSet) {
        let targets = offsets.map { records[$0] }
        let ids = Set(targets.map { $0.id })
        records.removeAll { ids.contains($0.id) }
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
    }

    public func update(_ record: CatLitterRecord) {
        guard let index = records.firstIndex(where: { $0.id == record.id }) else { return }
        records[index] = record
        records.sort { $0.date > $1.date }
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
    }

    public func clearAll() {
        records = []
        refresh()
        persist()
        LitterNotificationScheduler.shared.cancelAll()
    }

    private func refresh() {
        statistics = LitterStatistics.make(from: records, calendar: calendar)
    }

    // MARK: - 派生值

    public var lastRecord: CatLitterRecord? { records.first }

    public var lastDate: Date? { records.first?.date }

    /// 距上次换砂已经过去多久。
    public var elapsedSinceLast: TimeInterval? {
        guard let last = lastDate else { return nil }
        return Date().timeIntervalSince(last)
    }

    /// 按设定间隔推算的下次时间。
    public var nextDate: Date? {
        guard let last = lastDate else { return nil }
        return last.addingTimeInterval(reminderIntervalHours * 3600)
    }

    /// 距离下次还有多久，负值代表已超时。
    public var remainingToNext: TimeInterval? {
        guard let next = nextDate else { return nil }
        return next.timeIntervalSinceNow
    }

    public var isOverdue: Bool {
        guard let remaining = remainingToNext else { return false }
        return remaining <= 0
    }

    public func records(in range: LitterRange, now: Date = Date()) -> [CatLitterRecord] {
        guard let days = range.days, let start = calendar.date(byAdding: .day, value: -days, to: now) else {
            return records
        }
        return records.filter { $0.date >= start }
    }

    /// 按天聚合的次数，从旧到新。
    public func dailyBuckets(days: Int, now: Date = Date()) -> [(date: Date, count: Int)] {
        var result: [(Date, Int)] = []
        let startOfToday = calendar.startOfDay(for: now)
        for offset in stride(from: days - 1, through: 0, by: -1) {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: startOfToday) else { continue }
            let count = records.filter { calendar.isDate($0.date, inSameDayAs: day) }.count
            result.append((day, count))
        }
        return result
    }
}