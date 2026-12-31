import WidgetKit
import SwiftUI

struct CatLitterEntry: TimelineEntry {
    let date: Date
    let lastDate: Date?
    let todayCount: Int
    let monthCount: Int
    let total: Int
    let nextDate: Date?
}

struct CatLitterProvider: TimelineProvider {
    private static let sharedKey = "catlitter.snapshot"

    private func records() -> [CatLitterRecord] {
        if let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup),
           let data = try? Data(contentsOf: shared.appendingPathComponent("catlitter-records.json")),
           let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            return decoded
        }
        if let shared = UserDefaults(suiteName: LitterStore.appGroup),
           let data = shared.data(forKey: Self.sharedKey),
           let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            return decoded
        }
        if let data = UserDefaults.standard.data(forKey: Self.sharedKey),
           let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            return decoded
        }
        return []
    }

    private func intervalDays() -> Int {
        let defaults = UserDefaults(suiteName: LitterStore.appGroup) ?? .standard
        let stored = defaults.integer(forKey: LitterStore.intervalDaysKey)
        if stored > 0 {
            return min(max(stored, LitterStore.intervalRange.lowerBound), LitterStore.intervalRange.upperBound)
        }
        let legacyHours = defaults.double(forKey: LitterStore.legacyIntervalHoursKey)
        if legacyHours > 0 {
            return max(1, min(365, Int((legacyHours / 24).rounded())))
        }
        return LitterStore.defaultIntervalDays
    }

    private func makeEntry(at moment: Date) -> CatLitterEntry {
        let all = records()
        let stats = LitterStatistics.make(from: all, now: moment)
        let last = all.map { $0.timestamp }.max()
        let next = last?.addingTimeInterval(Double(intervalDays()) * 86400)
        return CatLitterEntry(
            date: moment,
            lastDate: last,
            todayCount: stats.today,
            monthCount: stats.last30Days,
            total: stats.total,
            nextDate: next
        )
    }

    func placeholder(in context: Context) -> CatLitterEntry {
        CatLitterEntry(date: Date(), lastDate: nil, todayCount: 0, monthCount: 0, total: 0, nextDate: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (CatLitterEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CatLitterEntry>) -> Void) {
        let now = Date()
        let current = makeEntry(at: now)
        var entries = [current]

        // 到期时刻插一条，让状态从「还有」翻成「已超时」。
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

    private var croppedBackground: UIImage? {
        let aspect: CGFloat = family == .systemMedium ? 2.06 : 1.0
        let ratio: CGFloat = family == .systemMedium ? 0.90 : 0.42
        return WidgetBackgroundStore.shared.cropped(
            dark: colorScheme == .dark,
            aspect: aspect,
            widthRatio: ratio,
            position: WidgetBackgroundStore.shared.position
        )
    }

    var body: some View {
        ZStack {
            background
            content
        }
        .widgetBackground()
    }

    @ViewBuilder private var background: some View {
        if let image = croppedBackground {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
            Color.black.opacity(0.34)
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
                    .foregroundColor(.white.opacity(0.75))
            }

            if let remaining {
                Text(isOverdue ? "已超时 \(LitterFormat.dayCountdown(remaining))"
                               : "还有 \(LitterFormat.dayCountdown(remaining))")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(isOverdue ? Color(red: 1.0, green: 0.44, blue: 0.44) : .white)
                    .minimumScaleFactor(0.55)
                    .lineLimit(1)

                if let next = entry.nextDate {
                    Text("下次 \(LitterFormat.day(next)) \(LitterFormat.time(next))")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                        .lineLimit(1)
                }

                Text("今日 \(entry.todayCount) · 30 天 \(entry.monthCount)")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
                    .lineLimit(1)
            } else {
                Text("还没有记录")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                Text("打开 App 记一笔")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

private extension View {
    @ViewBuilder func widgetBackground() -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget) {
                Color.black
            }
        } else {
            self
        }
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
