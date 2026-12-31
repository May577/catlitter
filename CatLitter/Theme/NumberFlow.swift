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

/// 带单位前缀的倒计时数字，沿用同一套滚动动效。
struct CountdownFlow: View {
    let title: String
    let value: String
    var color: Color = .white

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(color.opacity(0.65))

            Text(value)
                .font(.system(size: 46, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .id(value)
                .transition(.asymmetric(
                    insertion: .move(edge: .top).combined(with: .opacity),
                    removal: .move(edge: .bottom).combined(with: .opacity)
                ))
                .animation(Easing.spring, value: value)
        }
    }
}

/// 纯文本滚动版本，供小组件与静态预览复用。
struct NumberFlowText: View {
    let text: String
    var font: Font = .system(size: 22, weight: .bold, design: .rounded)
    var color: Color = .white

    var body: some View {
        Text(text)
            .font(font)
            .foregroundColor(color)
            .monospacedDigit()
            .minimumScaleFactor(0.6)
            .lineLimit(1)
    }
}
