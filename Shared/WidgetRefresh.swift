import Foundation
import WidgetKit

/// 写操作之后连续戳几次：0、0.3 秒、1 秒，避开 WidgetKit 的刷新合并与 iOS 15 的旧时间线复用。
enum WidgetRefresh {
    static let kind = "CatLitterWidget"

    static func poke() {
        fire()
        for delay in [0.3, 1.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                fire()
            }
        }
    }

    private static func fire() {
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
