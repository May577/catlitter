import Foundation
import WidgetKit

/// 任何写操作之后都戳一下桌面组件，让数据与背景立即生效。
enum WidgetRefresh {
    static func poke() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
