import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: LitterStore

    var body: some View {
        TabView {
            RecordView()
                .tabItem { Label("记录", systemImage: "drop.fill") }
            LitterStatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.fill") }
            LitterHistoryView()
                .tabItem { Label("历史", systemImage: "clock.arrow.circlepath") }
        }
        .accentColor(.cyan)
    }
}
