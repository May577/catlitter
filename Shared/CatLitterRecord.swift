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

/// 倒计时的整数表达，App、预览与小组件共用同一套文案。
public struct LitterCountdown: Equatable {
    /// 大字里的数字，缺省时说明不足一天。
    public let number: Int?
    /// 前缀：「还有」「已超时」「不足 1 天」。
    public let prefix: String
    public let isOverdue: Bool
    /// 完整一句话，如「还有 21 天换猫砂」。
    public let headline: String

    public static let none = LitterCountdown(number: nil, prefix: "", isOverdue: false, headline: "还没有记录")
}

public enum LitterFormat {
    /// 剩余秒数 → 整数倒计时。
    /// - 剩余不足一天：不足 1 天换猫砂
    /// - 剩余一天以上：还有 N 天换猫砂（ceil，至少 1）
    /// - 已超时：已超时 N 天换猫砂（ceil，至少 1，避免 0 天）
    public static func countdown(_ seconds: TimeInterval) -> LitterCountdown {
        guard seconds.isFinite else {
            return LitterCountdown(number: nil, prefix: "", isOverdue: false, headline: "—")
        }
        if seconds > 0 {
            if seconds < 86400 {
                return LitterCountdown(number: nil,
                                       prefix: "不足 1 天",
                                       isOverdue: false,
                                       headline: "不足 1 天换猫砂")
            }
            let days = max(1, Int((seconds / 86400).rounded(.up)))
            return LitterCountdown(number: days,
                                   prefix: "还有",
                                   isOverdue: false,
                                   headline: "还有 \(days) 天换猫砂")
        }
        let overdueDays = max(1, Int((abs(seconds) / 86400).rounded(.up)))
        return LitterCountdown(number: overdueDays,
                               prefix: "已超时",
                               isOverdue: true,
                               headline: "已超时 \(overdueDays) 天换猫砂")
    }

    /// 兼容旧调用：整数天数文案。
    public static func dayCountdown(_ seconds: TimeInterval) -> String {
        let value = countdown(seconds)
        guard let number = value.number else { return value.prefix }
        return "\(value.prefix) \(number) 天"
    }

    /// 以天为单位的间隔，整数。
    public static func days(_ interval: TimeInterval) -> String {
        guard interval.isFinite else { return "—" }
        let value = max(0, Int((interval / 86400).rounded(.down)))
        return "\(value) 天"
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