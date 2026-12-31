import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            RecordView()
                .tabItem {
                    Image(uiImage: EmojiIcon.poop)
                    Text("记录")
                }
            LitterStatsView()
                .tabItem {
                    Image(uiImage: EmojiIcon.render("📊", size: CGSize(width: 30, height: 30), fontSize: 22))
                    Text("统计")
                }
            LitterHistoryView()
                .tabItem {
                    Image(uiImage: EmojiIcon.render("📜", size: CGSize(width: 30, height: 30), fontSize: 22))
                    Text("历史")
                }
        }
        .accentColor(.cyan)
    }
}
