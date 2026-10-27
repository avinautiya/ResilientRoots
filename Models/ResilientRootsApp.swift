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

                    OpenAIService.configure(apiKey: (ProcessInfo.processInfo.environment["OPENAI_API_KEY"] ?? ""))
                }
        }
    }
}
