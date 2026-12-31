import WidgetKit
import SwiftUI

struct CatLitterEntry: TimelineEntry {
    let date: Date
    let lastDate: Date?
    let todayCount: Int
    let monthCount: Int
    let total: Int
    let nextDate: Date?
    let intervalDays: Int
    /// 背景清单版本号，变化时强制重建视图。
    let backgroundVersion: Int
}

struct CatLitterProvider: TimelineProvider {
    /// 记录与间隔来自同一个 App Group 状态文件。
    private func state() -> LitterState? {
        LitterStateFile.read()
    }

    private func makeEntry(at moment: Date) -> CatLitterEntry {
        let state = state()
        let records = state?.records ?? []
        let intervalDays = state?.intervalDays ?? LitterStore.defaultIntervalDays
        let stats = LitterStatistics.make(from: records, now: moment)
        let last = records.map { $0.timestamp }.max()
        let next = last?.addingTimeInterval(Double(intervalDays) * 86400)
        return CatLitterEntry(
            date: moment,
            lastDate: last,
            todayCount: stats.today,
            monthCount: stats.last30Days,
            total: stats.total,
            nextDate: next,
            intervalDays: intervalDays,
            backgroundVersion: WidgetBackgroundStore.shared.manifest.version
        )
    }

    func placeholder(in context: Context) -> CatLitterEntry {
        CatLitterEntry(date: Date(), lastDate: nil, todayCount: 0, monthCount: 0,
                       total: 0, nextDate: nil, intervalDays: LitterStore.defaultIntervalDays,
                       backgroundVersion: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (CatLitterEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CatLitterEntry>) -> Void) {
        let now = Date()
        let current = makeEntry(at: now)
        var entries = [current]

        if let next = current.nextDate, next > now {
            entries.append(makeEntry(at: next.addingTimeInterval(1)))
        }

        let fallback = now.addingTimeInterval(3600)
        if let last = entries.last, last.date < fallback {
            entries.append(makeEntry(at: fallback))
        }

        // 刚保存过就快速重载，绕开 iOS 15 对旧时间线的复用。
        let recentlySaved = Date().timeIntervalSince(WidgetBackgroundStore.shared.manifest.updatedAt) < 60
        let policy: TimelineReloadPolicy = recentlySaved
            ? .after(Date().addingTimeInterval(2))
            : .after(fallback)
        completion(Timeline(entries: entries, policy: policy))
    }
}

struct CatLitterWidgetEntryView: View {
    var entry: CatLitterEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme

    private var remaining: TimeInterval? {
        guard let next = entry.nextDate else { return nil }
        return next.timeIntervalSince(entry.date)
    }

    private var isOverdue: Bool {
        guard let remaining else { return false }
        return remaining <= 0
    }

    private var crop: WidgetCropResult? {
        let aspect: CGFloat = family == .systemMedium ? 2.06 : 1.0
        return WidgetBackgroundStore.shared.crop(dark: colorScheme == .dark, aspect: aspect)
    }

    var body: some View {
        contentBody
            .id(entry.backgroundVersion)
    }

    @ViewBuilder private var contentBody: some View {
        if #available(iOS 17.0, *) {
            core.containerBackground(for: .widget) {
                Color.black
            }
        } else {
            // iOS 15/16 的内容默认带边距，反向抵消后背景才能真正出血到组件边缘。
            core.padding(-16)
        }
    }

    /// 无卡片、无描边、无蒙层：只有照片和文字。
    private var core: some View {
        ZStack(alignment: .topLeading) {
            background
            content
                .padding(.horizontal, 15)
                .padding(.vertical, 13)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    @ViewBuilder private var background: some View {
        if let crop {
            Image(uiImage: crop.image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
        } else {
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.12, blue: 0.17),
                    Color(red: 0.02, green: 0.05, blue: 0.09)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var bigNumberSize: CGFloat {
        guard let remaining else { return 0 }
        let value = LitterFormat.countdown(remaining)
        if value.number == nil { return family == .systemMedium ? 26 : 22 }
        return family == .systemMedium ? 56 : 64
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Text("💩").font(.system(size: 12))
                Text("踩屎大王")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.88))
            }
            .shadow(color: .black.opacity(0.55), radius: 4, x: 0, y: 1)

            Spacer(minLength: 2)

            if let remaining {
                let countdown = LitterFormat.countdown(remaining)
                mainLine(countdown)
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    Text("还没有记录")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("打开 App 记一笔")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.8))
                }
                .shadow(color: .black.opacity(0.55), radius: 4, x: 0, y: 1)
            }

            Spacer(minLength: 2)

            VStack(alignment: .leading, spacing: 2) {
                if let next = entry.nextDate {
                    Text("\(LitterFormat.day(next)) \(LitterFormat.time(next)) · 每 \(entry.intervalDays) 天")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.82))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Text("今日 \(entry.todayCount) · 30天 \(entry.monthCount)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.72))
                    .lineLimit(1)
            }
            .shadow(color: .black.opacity(0.55), radius: 4, x: 0, y: 1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func mainLine(_ countdown: LitterCountdown) -> some View {
        let tint: Color = isOverdue ? Color(red: 1.0, green: 0.52, blue: 0.52) : .white
        return HStack(alignment: .firstTextBaseline, spacing: 5) {
            if let number = countdown.number {
                Text(countdown.prefix)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))

                Text("\(number)")
                    .font(.system(size: bigNumberSize, weight: .bold, design: .rounded))
                    .foregroundColor(tint)
                    .monospacedDigit()
                    .minimumScaleFactor(0.35)
                    .lineLimit(1)

                Text("天换猫砂")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(1)
            } else {
                Text(countdown.headline)
                    .font(.system(size: bigNumberSize, weight: .bold, design: .rounded))
                    .foregroundColor(tint)
                    .minimumScaleFactor(0.35)
                    .lineLimit(2)
            }
        }
        .shadow(color: .black.opacity(0.6), radius: 6, x: 0, y: 2)
    }
}

@main
struct CatLitterWidget: Widget {
    let kind = "CatLitterWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CatLitterProvider()) { entry in
            CatLitterWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("踩屎大王")
        .description("距上次换猫砂多久了")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
