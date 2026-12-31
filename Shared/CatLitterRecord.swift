import Foundation

/// 单次换猫砂的记录。
public struct CatLitterRecord: Codable, Identifiable, Hashable {
    public var id: UUID
    public var date: Date
    public var note: String

    public init(id: UUID = UUID(), date: Date = Date(), note: String = "") {
        self.id = id
        self.date = date
        self.note = note
    }

    /// 时间戳别名，便于外部按时间取值。
    public var timestamp: Date {
        get { date }
        set { date = newValue }
    }
}

public enum LitterRange: String, CaseIterable, Identifiable {
    case week
    case month
    case all

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .week: return "近 7 天"
        case .month: return "近 30 天"
        case .all: return "全部"
        }
    }

    public var days: Int? {
        switch self {
        case .week: return 7
        case .month: return 30
        case .all: return nil
        }
    }
}

/// 统计结果，App 与小组件共用。
public struct LitterStatistics: Codable, Hashable {
    public var total: Int
    public var today: Int
    public var last7Days: Int
    public var last30Days: Int
    public var averageInterval: TimeInterval?
    public var shortestInterval: TimeInterval?
    public var longestInterval: TimeInterval?

    public init(total: Int = 0,
                today: Int = 0,
                last7Days: Int = 0,
                last30Days: Int = 0,
                averageInterval: TimeInterval? = nil,
                shortestInterval: TimeInterval? = nil,
                longestInterval: TimeInterval? = nil) {
        self.total = total
        self.today = today
        self.last7Days = last7Days
        self.last30Days = last30Days
        self.averageInterval = averageInterval
        self.shortestInterval = shortestInterval
        self.longestInterval = longestInterval
    }

    public static let empty = LitterStatistics()

    public static func make(from records: [CatLitterRecord], calendar: Calendar = .current, now: Date = Date()) -> LitterStatistics {
        guard !records.isEmpty else { return .empty }
        let sorted = records.sorted { $0.date < $1.date }

        func count(since days: Int) -> Int {
            guard let start = calendar.date(byAdding: .day, value: -days, to: now) else { return 0 }
            return sorted.filter { $0.date >= start }.count
        }

        var gaps = [TimeInterval]()
        for index in 1..<sorted.count {
            gaps.append(sorted[index].date.timeIntervalSince(sorted[index - 1].date))
        }

        let today = sorted.filter { calendar.isDate($0.date, inSameDayAs: now) }.count
        return LitterStatistics(
            total: sorted.count,
            today: today,
            last7Days: count(since: 6),
            last30Days: count(since: 29),
            averageInterval: gaps.isEmpty ? nil : gaps.reduce(0, +) / Double(gaps.count),
            shortestInterval: gaps.min(),
            longestInterval: gaps.max()
        )
    }
}

public enum LitterFormat {
    /// 以天为单位的倒计时，保留一位小数。
    public static func dayCountdown(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite else { return "—" }
        return String(format: "%.1f 天", abs(seconds) / 86400)
    }

    /// 以天为单位的间隔，保留一位小数。
    public static func days(_ interval: TimeInterval) -> String {
        guard interval.isFinite else { return "—" }
        return String(format: "%.1f 天", interval / 86400)
    }

    public static func duration(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "—" }
        let total = Int(seconds.rounded())
        let days = total / 86400
        let hours = (total % 86400) / 3600
        let minutes = (total % 3600) / 60
        if days > 0 { return "\(days) 天 \(hours) 小时" }
        if hours > 0 { return "\(hours) 小时 \(minutes) 分" }
        return "\(minutes) 分"
    }

    public static func compactDuration(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "—" }
        let total = Int(seconds.rounded())
        let days = total / 86400
        let hours = (total % 86400) / 3600
        if days > 0 { return "\(days)天" }
        if hours > 0 { return "\(hours)小时" }
        return "\(total / 60)分"
    }

    public static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.calendar = calendar
        if calendar.isDateInToday(date) { return "今天" }
        if calendar.isDateInYesterday(date) { return "昨天" }
        formatter.dateFormat = "M 月 d 日"
        return formatter.string(from: date)
    }

    public static func time(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}