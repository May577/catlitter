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
}

struct CatLitterProvider: TimelineProvider {
    /// 记录与间隔来自同一个 App Group 状态文件，绝不各读各的。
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
            intervalDays: intervalDays
        )
    }

    func placeholder(in context: Context) -> CatLitterEntry {
        CatLitterEntry(date: Date(), lastDate: nil, todayCount: 0, monthCount: 0,
                       total: 0, nextDate: nil, intervalDays: LitterStore.defaultIntervalDays)
    }

    func getSnapshot(in context: Context, completion: @escaping (CatLitterEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CatLitterEntry>) -> Void) {
        let now = Date()
        let current = makeEntry(at: now)
        var entries = [current]

        // 到期时刻插一条，让「还有」翻成「已超时」。
        if let next = current.nextDate, next > now {
            entries.append(makeEntry(at: next.addingTimeInterval(1)))
        }

        // 一小时兜底刷新。
        let fallback = now.addingTimeInterval(3600)
        if let last = entries.last, last.date < fallback {
            entries.append(makeEntry(at: fallback))
        }

        completion(Timeline(entries: entries, policy: .after(fallback)))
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
        let ratio: CGFloat = family == .systemMedium ? 0.90 : 0.42
        return WidgetBackgroundStore.shared.crop(
            dark: colorScheme == .dark,
            aspect: aspect,
            widthRatio: ratio
        )
    }

    var body: some View {
        if #available(iOS 17.0, *) {
            core.containerBackground(for: .widget) {
                Color.black
            }
        } else {
            // iOS 15/16 给内容留了默认边距，这里反向抵消，背景才能铺满整个组件。
            core.padding(-16)
        }
    }

    private var core: some View {
        ZStack(alignment: .topLeading) {
            background
            Color.black.opacity(0.30)
            content.padding(14)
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

    private var content: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Text("💩").font(.system(size: 11))
                Text("踩屎大王")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.78))
            }

            if let remaining {
                let countdown = LitterFormat.countdown(remaining)
                Text(countdown.headline)
                    .font(.system(size: countdown.number == nil ? 15 : 19, weight: .bold, design: .rounded))
                    .foregroundColor(isOverdue ? Color(red: 1.0, green: 0.44, blue: 0.44) : .white)
                    .minimumScaleFactor(0.5)
                    .lineLimit(2)

                if let next = entry.nextDate {
                    Text("下次 \(LitterFormat.day(next)) \(LitterFormat.time(next)) · 每 \(entry.intervalDays) 天")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.55))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }

                Text("今日 \(entry.todayCount) · 30 天 \(entry.monthCount)")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
                    .lineLimit(1)
            } else {
                Text("还没有记录")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                Text("打开 App 记一笔")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.55))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
