import SwiftUI

/// 统一的动画曲线，避免各处手写 duration。
enum Easing {
    static let spring = Animation.spring(response: 0.42, dampingFraction: 0.82)
    static let bouncy = Animation.spring(response: 0.5, dampingFraction: 0.68)
    static let quick = Animation.easeOut(duration: 0.18)
    static let smooth = Animation.easeInOut(duration: 0.28)
    static let slow = Animation.easeInOut(duration: 0.45)
}

/// 自适应步长：避免每次状态变化都重排整屏。
extension Animation {
    static func adaptive(_ reduceMotion: Bool) -> Animation {
        reduceMotion ? .linear(duration: 0.01) : Easing.spring
    }
}
