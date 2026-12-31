import Foundation
import UserNotifications

/// 下一次换猫砂的本地提醒。权限没给时静默跳过，不影响记录功能。
public final class LitterNotificationScheduler {
    public static let shared = LitterNotificationScheduler()

    private let center = UNUserNotificationCenter.current()
    private let identifier = "catlitter.next-change"

    private init() {}

    public func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion?(granted) }
        }
    }

    public func reschedule(store: LitterStore) {
        let next = store.nextDate
        let intervalHours = store.reminderIntervalHours
        cancelAll()
        guard let next = next else { return }
        let interval = next.timeIntervalSinceNow
        schedule(after: max(2, interval), intervalHours: intervalHours)
    }

    public func cancelAll() {
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    private func schedule(after seconds: TimeInterval, intervalHours: Double) {
        let content = UNMutableNotificationContent()
        content.title = "该换猫砂了"
        content.body = "距上次更换已超过 \(Int(intervalHours)) 小时，去记一笔吧。"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request) { _ in }
    }
}