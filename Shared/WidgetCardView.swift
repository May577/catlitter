import SwiftUI

/// 组件尺寸档位，App 预览与桌面组件共用。
enum WidgetSize {
    case small
    case medium

    /// 小号严格 1:1；中号 364:170 ≈ 2.141。
    var aspect: CGFloat { self == .medium ? 364.0 / 170.0 : 1.0 }
    /// 主文案字号：小号更大，中号稍收。
    var headlineSize: CGFloat { self == .medium ? 23 : 26 }
    var headlineLines: Int { 2 }
    var paddingH: CGFloat { self == .medium ? 18 : 15 }
    var paddingV: CGFloat { 15 }
}

/// 小组件唯一的视觉实现：极简两行 —— 「💩 踩屎大王」与一句主文案。
/// 桌面组件与 App 内预览都渲染这一个视图，字号、换行、背景裁剪完全同源。
struct WidgetCardView: View {
    let countdown: LitterCountdown?
    let size: WidgetSize
    let colorScheme: ColorScheme

    private var crop: WidgetCropResult? {
        WidgetBackgroundStore.shared.crop(dark: colorScheme == .dark, aspect: size.aspect)
    }

    var body: some View {
        content
            .padding(.horizontal, size.paddingH)
            .padding(.vertical, size.paddingV)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(backgroundLayer)
    }

    /// 只有背景层用负 padding 抵消 WidgetKit 默认边距，文字留在正常内边距里。
    @ViewBuilder private var backgroundLayer: some View {
        if let crop {
            Image(uiImage: crop.image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(-16)
        } else {
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.12, blue: 0.17),
                    Color(red: 0.02, green: 0.05, blue: 0.09)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .padding(-16)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Text("💩").font(.system(size: 13))
                Text("踩屎大王")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
                    .lineLimit(1)
            }
            .shadow(color: .black.opacity(0.55), radius: 4, x: 0, y: 1)

            Spacer(minLength: 6)

            headline

            Spacer(minLength: 0)
        }
    }

    @ViewBuilder private var headline: some View {
        if let countdown {
            Text(countdown.headline)
                .font(.system(size: size.headlineSize, weight: .bold, design: .rounded))
                .foregroundColor(countdown.isOverdue ? Color(red: 1.0, green: 0.52, blue: 0.52) : .white)
                .lineLimit(size.headlineLines)
                .minimumScaleFactor(0.55)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
        } else {
            Text("还没有记录")
                .font(.system(size: size.headlineSize, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
        }
    }
}
