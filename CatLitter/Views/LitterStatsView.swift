import SwiftUI

struct LitterStatsView: View {
    @EnvironmentObject private var store: LitterStore
    @State private var range: LitterRange = .week

    private var buckets: [(date: Date, count: Int)] {
        store.dailyBuckets(days: range.days ?? 30)
    }

    private var maxCount: Int {
        max(buckets.map { $0.count }.max() ?? 0, 1)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header
                rangePicker
                summaryCard
                chartCard
                intervalCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 118)
        }
        .background(backgroundLayer)
        .overlay(alignment: .top) { topMask }
    }

    private var backgroundLayer: some View {
        LinearGradient(
            colors: [
                Color(red: 0.05, green: 0.11, blue: 0.16),
                Color(red: 0.02, green: 0.05, blue: 0.09)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var topMask: some View {
        LinearGradient(
            colors: [
                Color(red: 0.05, green: 0.11, blue: 0.16),
                Color(red: 0.05, green: 0.11, blue: 0.16).opacity(0.92),
                Color(red: 0.05, green: 0.11, blue: 0.16).opacity(0)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: 80)
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }

    private var header: some View {
        HStack(spacing: 8) {
            Text("💩").font(.system(size: 20))
            Text("踩屎统计")
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundColor(.white)
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rangePicker: some View {
        Picker("范围", selection: $range) {
            ForEach(LitterRange.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .padding(4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var summaryCard: some View {
        let stats = store.statistics
        return HStack(spacing: 12) {
            block(title: "今日", value: "\(stats.today)")
            block(title: "近 7 天", value: "\(stats.last7Days)")
            block(title: "近 30 天", value: "\(stats.last30Days)")
            block(title: "累计", value: "\(stats.total)")
        }
        .liquidGlass(tint: .cyan.opacity(0.14))
    }

    private func block(title: String, value: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .monospacedDigit()
            Text(title)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(range == .week ? "最近 7 天分布" : "最近 30 天分布")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))

            barChart

            HStack {
                Text(buckets.first.map { LitterFormat.day($0.date) } ?? "")
                Spacer()
                Text(buckets.last.map { LitterFormat.day($0.date) } ?? "")
            }
            .font(.system(size: 10, weight: .medium, design: .rounded))
            .foregroundColor(.white.opacity(0.35))
        }
        .liquidGlass(tint: .mint.opacity(0.14))
    }

    private var barChart: some View {
        GeometryReader { area in
            let spacing: CGFloat = range == .week ? 10 : 4
            let width = (area.size.width - spacing * CGFloat(max(buckets.count - 1, 1))) / CGFloat(max(buckets.count, 1))
            HStack(alignment: .bottom, spacing: spacing) {
                ForEach(Array(buckets.enumerated()), id: \.offset) { _, bucket in
                    let ratio = CGFloat(bucket.count) / CGFloat(maxCount)
                    RoundedRectangle(cornerRadius: range == .week ? 6 : 3, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [.cyan.opacity(0.9), .mint.opacity(0.55)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: max(width, 2), height: max(4, area.size.height * ratio))
                        .overlay(alignment: .top) {
                            if range == .week, bucket.count > 0 {
                                Text("\(bucket.count)")
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundColor(.white.opacity(0.85))
                                    .offset(y: -12)
                            }
                        }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .frame(height: 150)
    }

    private var intervalCard: some View {
        let stats = store.statistics
        return VStack(alignment: .leading, spacing: 12) {
            Text("间隔分析")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))

            row(title: "平均间隔", value: stats.averageInterval.map { LitterFormat.duration($0) } ?? "—")
            row(title: "最短间隔", value: stats.shortestInterval.map { LitterFormat.duration($0) } ?? "—")
            row(title: "最长间隔", value: stats.longestInterval.map { LitterFormat.duration($0) } ?? "—")

            if stats.total < 2 {
                Text("至少两次记录后才能算间隔")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(tint: .purple.opacity(0.14))
    }

    private func row(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.55))
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.white)
                .monospacedDigit()
        }
    }
}
