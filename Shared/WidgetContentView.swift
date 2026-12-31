import SwiftUI

/// 组件尺寸档位，App 预览与桌面组件共用。
enum WidgetSize {
    case small
    case medium

    var aspect: CGFloat { self == .medium ? 2.06 : 1.0 }
    var bigNumberSize: CGFloat { self == .medium ? 44 : 54 }
    var paddingH: CGFloat { self == .medium ? 18 : 16 }
    var paddingV: CGFloat { self == .medium ? 14 : 15 }
}

/// 小组件的唯一内容视图：桌面组件与 App 内预览都渲染这一个视图，
/// 字号、换行、文案、背景裁剪全部同源。
struct WidgetContentView: View {
    let countdown: LitterCountdown?
    let nextDate: Date?
    let intervalDays: Int
    let todayCount: Int
    let monthCount: Int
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

    // MARK: - 背景

    /// 背景通过负 padding 抵消 WidgetKit 默认内容边距，做到全出血；文字留在这层的内边距里。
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

    // MARK: - 内容

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            title
            Spacer(minLength: 3)
            middle
            Spacer(minLength: 3)
            footer
        }
    }

    private var title: some View {
        HStack(spacing: 5) {
            Text("💩").font(.system(size: 13))
            Text("踩屎大王")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.92))
                .lineLimit(1)
        }
        .shadow(color: .black.opacity(0.55), radius: 4, x: 0, y: 1)
    }

    @ViewBuilder private var middle: some View {
        if let countdown {
            if let number = countdown.number {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(countdown.prefix)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                        .fixedSize()

                    Text("\(number)")
                        .font(.system(size: size.bigNumberSize, weight: .bold, design: .rounded))
                        .foregroundColor(countdown.isOverdue ? Color(red: 1.0, green: 0.52, blue: 0.52) : .white)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .layoutPriority(1)

                    Text("天换猫砂")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                        .fixedSize()
                }
                .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
            } else {
                Text(countdown.headline)
                    .font(.system(size: size.bigNumberSize * 0.42, weight: .bold, design: .rounded))
                    .foregroundColor(countdown.isOverdue ? Color(red: 1.0, green: 0.52, blue: 0.52) : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
            }
        } else {
            VStack(alignment: .leading, spacing: 3) {
                Text("还没有记录")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("打开 App 记一笔")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.82))
                    .lineLimit(1)
            }
            .shadow(color: .black.opacity(0.55), radius: 4, x: 0, y: 1)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let nextDate {
                Text("下次 \(LitterFormat.day(nextDate)) \(LitterFormat.time(nextDate)) · 每\(intervalDays)天")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.86))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text("今日 \(todayCount) · 30天 \(monthCount)")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.76))
                .lineLimit(1)
        }
        .shadow(color: .black.opacity(0.55), radius: 4, x: 0, y: 1)
    }
}
