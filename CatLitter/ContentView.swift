import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case record
    case stats
    case history

    var id: String { rawValue }

    var title: String {
        switch self {
        case .record: return "记录"
        case .stats: return "统计"
        case .history: return "历史"
        }
    }

    var symbol: String {
        switch self {
        case .record: return "pawprint.fill"
        case .stats: return "chart.bar.fill"
        case .history: return "clock.arrow.circlepath"
        }
    }
}

struct ContentView: View {
    @State private var tab: AppTab = .record

    var body: some View {
        ZStack(alignment: .bottom) {
            pages
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            FloatingTabBar(selection: $tab)
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
        }
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.11, blue: 0.16),
                    Color(red: 0.02, green: 0.05, blue: 0.09)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        )
    }

    @ViewBuilder private var pages: some View {
        switch tab {
        case .record:
            RecordView()
        case .stats:
            LitterStatsView()
        case .history:
            LitterHistoryView()
        }
    }
}

struct FloatingTabBar: View {
    @Binding var selection: AppTab

    private let selectedFill = LinearGradient(
        colors: [
            Color(red: 0.13, green: 0.30, blue: 0.50),
            Color(red: 0.07, green: 0.17, blue: 0.31)
        ],
        startPoint: .top,
        endPoint: .bottom
    )
    private let selectedStroke = Color(red: 0.48, green: 0.77, blue: 1.0)
    private let selectedTint = Color(red: 0.62, green: 0.86, blue: 1.0)
    private let idleTint = Color.white.opacity(0.70)

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { item in
                itemButton(item)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 7)
        .frame(height: 74)
        .background(
            ZStack {
                Capsule(style: .continuous).fill(.ultraThinMaterial)
                Capsule(style: .continuous)
                    .fill(Color(red: 0.06, green: 0.08, blue: 0.11).opacity(0.74))
            }
        )
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.42), radius: 20, x: 0, y: 12)
    }

    private func itemButton(_ item: AppTab) -> some View {
        let isSelected = selection == item
        return Button {
            guard selection != item else { return }
            withAnimation(Easing.spring) { selection = item }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: item.symbol)
                    .font(.system(size: 18, weight: .semibold))
                Text(item.title)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            .foregroundColor(isSelected ? selectedTint : idleTint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                Group {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(selectedFill)
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(selectedStroke.opacity(0.55), lineWidth: 1)
                            )
                    }
                }
            )
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
