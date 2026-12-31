import WidgetKit
import SwiftUI

struct CatLitterEntry: TimelineEntry {
    let date: Date
    let lastDate: Date?
    let todayCount: Int
    let monthCount: Int
    let total: Int
    let nextDate: Date?
    let countdown: LitterCountdown?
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
        let countdown = next.map { LitterFormat.countdown($0.timeIntervalSince(moment)) }
        return CatLitterEntry(
            date: moment,
            lastDate: last,
            todayCount: stats.today,
            monthCount: stats.last30Days,
            total: stats.total,
            nextDate: next,
            countdown: countdown,
            intervalDays: intervalDays,
            backgroundVersion: WidgetBackgroundStore.shared.manifest.version
        )
    }

    func placeholder(in context: Context) -> CatLitterEntry {
        CatLitterEntry(date: Date(), lastDate: nil, todayCount: 0, monthCount: 0,
                       total: 0, nextDate: nil, countdown: nil,
                       intervalDays: LitterStore.defaultIntervalDays, backgroundVersion: 0)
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

    private var size: WidgetSize {
        family == .systemMedium ? .medium : .small
    }

    var body: some View {
        WidgetContentView(countdown: entry.countdown,
                          nextDate: entry.nextDate,
                          intervalDays: entry.intervalDays,
                          todayCount: entry.todayCount,
                          monthCount: entry.monthCount,
                          size: size,
                          colorScheme: colorScheme)
            .id(entry.backgroundVersion)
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
