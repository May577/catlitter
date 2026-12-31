import SwiftUI

/// 液态玻璃卡片：iOS 15 用 .ultraThinMaterial，叠一层渐变描边做高光。
struct LiquidGlassCard: ViewModifier {
    var cornerRadius: CGFloat = 26
    var tint: Color = .cyan.opacity(0.18)
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [tint, .clear],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.42), .white.opacity(0.05), .white.opacity(0.22)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.32), radius: 22, x: 0, y: 12)
    }
}

/// 玻璃按钮。
struct LiquidGlassButtonStyle: ButtonStyle {
    var prominent: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundColor(prominent ? .black : .white)
            .padding(.vertical, prominent ? 18 : 12)
            .padding(.horizontal, prominent ? 26 : 18)
            .frame(maxWidth: prominent ? .infinity : nil)
            .background(
                Group {
                    if prominent {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.cyan, .mint],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    } else {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(.ultraThinMaterial)
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: prominent ? 22 : 18, style: .continuous)
                    .strokeBorder(.white.opacity(0.22), lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Easing.quick, value: configuration.isPressed)
    }
}

extension View {
    func liquidGlass(cornerRadius: CGFloat = 26,
                     tint: Color = .cyan.opacity(0.18),
                     padding: CGFloat = 18) -> some View {
        modifier(LiquidGlassCard(cornerRadius: cornerRadius, tint: tint, padding: padding))
    }
}
