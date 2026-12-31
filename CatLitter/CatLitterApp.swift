import SwiftUI

@main
struct CatLitterApp: App {
    @StateObject private var store = LitterStore()
    @StateObject private var toast = ToastCenter()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .environmentObject(toast)
                .preferredColorScheme(.dark)
                .onAppear {
                    LitterNotificationScheduler.shared.requestAuthorization()
                    LitterNotificationScheduler.shared.reschedule(store: store)
                }
        }
    }
}
