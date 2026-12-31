import Foundation
import WidgetKit

/// 任何写操作之后都戳桌面组件：按 kind 命中 + 全量，再延时补一次，避开系统的刷新合并。
enum WidgetRefresh {
    static let kind = "CatLitterWidget"

    static func poke() {
        fire()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            fire()
        }
    }

    private static func fire() {
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
