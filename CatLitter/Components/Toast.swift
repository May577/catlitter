import SwiftUI

/// 全局轻提示。
final class ToastCenter: ObservableObject {
    @Published var message: String?
    @Published var symbol: String = "checkmark.circle.fill"

    private var dismissWork: DispatchWorkItem?

    func show(_ text: String, symbol: String = "checkmark.circle.fill", duration: Double = 1.8) {
        DispatchQueue.main.async {
            self.message = text
            self.symbol = symbol
        }
        dismissWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.message = nil
        }
        dismissWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }
}

struct ToastOverlay: ViewModifier {
    @EnvironmentObject private var toast: ToastCenter

    func body(content: Content) -> some View {
        content.overlay(alignment: .top) {
            if let message = toast.message {
                HStack(spacing: 8) {
                    Image(systemName: toast.symbol)
                        .foregroundColor(.cyan)
                    Text(message)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.18), lineWidth: 1))
                .shadow(color: .black.opacity(0.28), radius: 14, y: 8)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(Easing.spring, value: toast.message)
            }
        }
    }
}

extension View {
    func toastOverlay() -> some View { modifier(ToastOverlay()) }
}
