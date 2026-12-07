import SwiftUI
import UserNotifications

@main
struct BatyrAIApp: App {
    @State private var settings = AppSettings()

    init() {
        UNUserNotificationCenter.current().delegate = PortraitNotificationDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .preferredColorScheme(.light)
        }
    }
}
