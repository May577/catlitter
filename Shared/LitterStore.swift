import Foundation
import Combine

/// 记录存储。
///
/// 正式读写只走 App Group 容器，让主 App 与小组件读同一份数据。
/// 容器不可用时退回临时目录，仅供预览与占位，不参与正式持久化。
public final class LitterStore: ObservableObject {
    public static let appGroup = "group.com.caishidawang.shared"
    public static let snapshotKey = "catlitter.snapshot"
    public static let intervalDaysKey = "catlitter.intervalDays"
    /// 旧版本按小时存的字段，读到后按 hours / 24 换算成天。
    public static let legacyIntervalHoursKey = "catlitter.intervalHours"

    public static let defaultIntervalDays = 3
    public static let intervalRange: ClosedRange<Int> = 1...365

    @Published public private(set) var records: [CatLitterRecord] = []
    @Published public private(set) var statistics: LitterStatistics = .empty

    @Published public var intervalDays: Int = LitterStore.defaultIntervalDays {
        didSet {
            if intervalDays < Self.intervalRange.lowerBound {
                intervalDays = Self.intervalRange.lowerBound
                return
            }
            if intervalDays > Self.intervalRange.upperBound {
                intervalDays = Self.intervalRange.upperBound
                return
            }
            guard intervalDays != oldValue else { return }
            persistSettings()
            LitterNotificationScheduler.shared.reschedule(store: self)
            WidgetRefresh.poke()
        }
    }

    private let calendar: Calendar
    private let queue = DispatchQueue(label: "com.catlitter.store", qos: .utility)

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
        self.intervalDays = LitterStore.readIntervalDays()
        load()
    }

    // MARK: - App Group

    /// App Group 容器。拿不到时返回临时目录，仅用于预览占位。
    public var containerDirectory: URL {
        if let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup) {
            return shared
        }
        let preview = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("catlitter-preview", isDirectory: true)
        try? FileManager.default.createDirectory(at: preview, withIntermediateDirectories: true)
        return preview
    }

    /// 正式读写是否落在 App Group 里。
    public var isUsingAppGroup: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup) != nil
    }

    public var recordsURL: URL {
        containerDirectory.appendingPathComponent("catlitter-records.json")
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: LitterStore.appGroup) ?? .standard
    }

    // MARK: - 间隔天数

    private static func readIntervalDays() -> Int {
        let defaults = LitterStore.defaults
        let stored = defaults.integer(forKey: LitterStore.intervalDaysKey)
        if stored > 0 {
            return min(max(stored, intervalRange.lowerBound), intervalRange.upperBound)
        }

        // 旧字段兼容：小时换算成天，最少 1 天。
        let legacyHours = defaults.double(forKey: LitterStore.legacyIntervalHoursKey)
        if legacyHours > 0 {
            let days = max(1, min(365, Int((legacyHours / 24).rounded())))
            defaults.set(days, forKey: LitterStore.intervalDaysKey)
            defaults.removeObject(forKey: LitterStore.legacyIntervalHoursKey)
            return days
        }

        return defaultIntervalDays
    }

    private func persistSettings() {
        LitterStore.defaults.set(intervalDays, forKey: LitterStore.intervalDaysKey)
    }

    // MARK: - 读写

    public func load() {
        var loaded: [CatLitterRecord] = []
        if let data = try? Data(contentsOf: recordsURL),
           let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            loaded = decoded
        } else if let data = LitterStore.defaults.data(forKey: LitterStore.snapshotKey),
                  let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            loaded = decoded
        }
        // 顺序以文件里保存的用户拖拽结果为准，不按时间重排。
        records = loaded
        statistics = LitterStatistics.make(from: records, calendar: calendar)
    }

    private func persist() {
        let snapshot = records
        let url = recordsURL
        queue.async {
            guard let data = try? JSONEncoder().encode(snapshot) else { return }
            try? data.write(to: url, options: .atomic)
            LitterStore.defaults.set(data, forKey: LitterStore.snapshotKey)
        }
    }

    // MARK: - 变更

    public func add(date: Date = Date(), note: String = "") {
        records.insert(CatLitterRecord(date: date, note: note), at: 0)
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
        WidgetRefresh.poke()
    }

    /// 拖拽排序，顺序写回文件。
    public func move(from source: IndexSet, to destination: Int) {
        records.move(fromOffsets: source, toOffset: destination)
        persist()
        WidgetRefresh.poke()
    }

    public func delete(_ record: CatLitterRecord) {
        records.removeAll { $0.id == record.id }
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
        WidgetRefresh.poke()
    }

    public func delete(at offsets: IndexSet) {
        let ids = Set(offsets.map { records[$0].id })
        records.removeAll { ids.contains($0.id) }
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
        WidgetRefresh.poke()
    }

    public func update(_ record: CatLitterRecord) {
        guard let index = records.firstIndex(where: { $0.id == record.id }) else { return }
        records[index] = record
        refresh()
        persist()
        LitterNotificationScheduler.shared.reschedule(store: self)
        WidgetRefresh.poke()
    }

    public func clearAll() {
        records = []
        refresh()
        persist()
        LitterNotificationScheduler.shared.cancelAll()
        WidgetRefresh.poke()
    }

    private func refresh() {
        statistics = LitterStatistics.make(from: records, calendar: calendar)
    }

    // MARK: - 派生值

    public var lastRecord: CatLitterRecord? {
        guard let latest = latestTimestamp else { return nil }
        return records.first { $0.timestamp == latest }
    }

    /// 最近一次记录的时间，与列表顺序无关。
    public var latestTimestamp: Date? {
        records.map(\.timestamp).max()
    }

    public var lastDate: Date? { latestTimestamp }

    /// 距上次换砂已经过去多久。
    public var elapsedSinceLast: TimeInterval? {
        guard let last = lastDate else { return nil }
        return Date().timeIntervalSince(last)
    }

    /// 按设定的天数推算的下次时间。
    public var nextDate: Date? {
        guard let last = lastDate else { return nil }
        return last.addingTimeInterval(Double(intervalDays) * 86400)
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