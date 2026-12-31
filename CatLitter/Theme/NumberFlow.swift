import SwiftUI

/// 数字变化时的滚动/淡入效果。iOS 15 没有 numericText 转场，这里用位移加透明度实现。
struct NumberFlow: View {
    let value: Int
    var font: Font = .system(size: 52, weight: .bold, design: .rounded)
    var color: Color = .white

    var body: some View {
        Text("\(value)")
            .font(font)
            .foregroundColor(color)
            .monospacedDigit()
            .id(value)
            .transition(.asymmetric(
                insertion: .move(edge: .top).combined(with: .opacity),
                removal: .move(edge: .bottom).combined(with: .opacity)
            ))
            .animation(Easing.spring, value: value)
    }
}

/// 单位后缀，跟随数字基线对齐。
struct NumberFlowUnit: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundColor(.white.opacity(0.55))
            .padding(.bottom, 6)
    }
}
