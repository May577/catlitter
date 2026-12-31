import Foundation
import UserNotifications

/// 下一次换猫砂的本地提醒。
///
/// 用 UNCalendarNotificationTrigger 按绝对时间触发，不依赖进程存活。
/// 每次重排都是先清掉同一 identifier 的待发请求，再加一条新的。
public final class LitterNotificationScheduler {
    public static let shared = LitterNotificationScheduler()

    public static let identifier = "cat_litter.next_change"
    /// 已经过期时延迟多久补发。
    public static let overdueGrace: TimeInterval = 5

    private let center = UNUserNotificationCenter.current()

    private init() {}

    public func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion?(granted) }
        }
    }

    public func reschedule(store: LitterStore) {
        let now = Date()
        let intervalDays = store.intervalDays
        guard let due = store.nextDate else {
            cancelAll()
            return
        }
        let fireDate = due > now ? due : now.addingTimeInterval(Self.overdueGrace)
        cancelAll()
        schedule(at: fireDate, intervalDays: intervalDays)
    }

    public func cancelAll() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier])
        center.removeDeliveredNotifications(withIdentifiers: [Self.identifier])
    }

    private func schedule(at fireDate: Date, intervalDays: Int) {
        let content = UNMutableNotificationContent()
        content.title = "该换猫砂了"
        content.body = "距上次更换已超过 \(intervalDays) 天，去记一笔吧。"
        content.sound = .default

        let calendar = Calendar.current
        let components = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: Self.identifier, content: content, trigger: trigger)
        center.add(request) { _ in }
    }
}