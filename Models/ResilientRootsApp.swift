import SwiftUI
import UserNotifications

@main
struct ResilientRootsApp: App {
    var body: some Scene {
        WindowGroup {
            AuthContainerView()
                .onAppear {
                    // Request notification permission
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                        if granted {
                            print("Notification permission granted")
                        }
                    }
                    // Configure the OpenAI API key in the app settings.
                }
        }
    }
}
