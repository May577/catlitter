import WidgetKit
import SwiftUI

struct CatLitterEntry: TimelineEntry {
    let date: Date
    let lastDate: Date?
    let todayCount: Int
    let total: Int
    let nextDate: Date?
}

struct CatLitterProvider: TimelineProvider {
    private static let sharedKey = "catlitter.snapshot"

    private func records() -> [CatLitterRecord] {
        if let shared = UserDefaults(suiteName: LitterStore.appGroup),
           let data = shared.data(forKey: Self.sharedKey),
           let decoded = try? JSONDecoder().decode([CatLitterRecord].self, from: data) {
            return decoded
        }
        if let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: LitterStore.appGroup),
           let data = try? Data(contentsOf: shared.appendingPathComponent("catlitter-records.json")),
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

    private func entry() -> CatLitterEntry {
        let all = records()
        let stats = LitterStatistics.make(from: all)
        let last = all.map { $0.date }.max()
        let next = last?.addingTimeInterval(Double(intervalDays()) * 86400)
        return CatLitterEntry(
            date: Date(),
            lastDate: last,
            todayCount: stats.today,
            total: stats.total,
            nextDate: next
        )
    }

    func placeholder(in context: Context) -> CatLitterEntry {
        CatLitterEntry(date: Date(), lastDate: nil, todayCount: 0, total: 0, nextDate: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (CatLitterEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CatLitterEntry>) -> Void) {
        let current = entry()
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [current], policy: .after(next)))
    }
}

struct CatLitterWidgetEntryView: View {
    var entry: CatLitterEntry

    private var elapsed: String {
        guard let last = entry.lastDate else { return "—" }
        return LitterFormat.days(Date().timeIntervalSince(last))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: "drop.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.cyan)
                Text("CatLitter")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.65))
            }

            if entry.lastDate == nil {
                Text("还没有记录")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(.white)
                Text("打开 App 记一笔")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
            } else {
                Text(elapsed)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.7)
                Text("今日 \(entry.todayCount) 次 · 累计 \(entry.total) 次")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .widgetBackground()
    }
}

private extension View {
    @ViewBuilder func widgetBackground() -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget) {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.11, blue: 0.16),
                        Color(red: 0.02, green: 0.05, blue: 0.09)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        } else {
            self.padding(12)
                .background(
                    LinearGradient(
                        colors: [
                            Color(red: 0.05, green: 0.11, blue: 0.16),
                            Color(red: 0.02, green: 0.05, blue: 0.09)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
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
        .configurationDisplayName("CatLitter")
        .description("距上次换猫砂多久了。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
