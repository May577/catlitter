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

/// 倒计时大字：整数天数，沿用 NumberFlow 的滚动动效。
struct CountdownFlow: View {
    let countdown: LitterCountdown
    var color: Color = .white

    private var unitColor: Color { color.opacity(0.72) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            if let number = countdown.number {
                Text(countdown.prefix)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundColor(unitColor)

                Text("\(number)")
                    .font(.system(size: 46, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .id(number)
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .move(edge: .bottom).combined(with: .opacity)
                    ))

                Text("天换猫砂")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundColor(unitColor)
            } else {
                Text(countdown.headline)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(color)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .id(countdown.headline)
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .move(edge: .bottom).combined(with: .opacity)
                    ))
            }
        }
        .animation(Easing.spring, value: countdown)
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
