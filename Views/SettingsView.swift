import SwiftUI

struct SettingsView: View {
    @AppStorage("enableFloodNotifications") private var floodAlerts = true
    @AppStorage("enableChecklistNotifications") private var reminders = true
    @State private var connectionKey = ""
    @State private var saved = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                EditorialHeading(number: "03 / YOUR APP", title: "Settle in.\nSet it up.")
                VStack(alignment: .leading, spacing: 18) {
                    Label("Stay in the loop", systemImage: "bell.badge").font(AppType.heading(21))
                    Toggle(isOn: $floodAlerts) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Flood alerts").font(AppType.label(15))
                            Text("Updates when flood conditions change.").font(AppType.body(12)).foregroundStyle(AppPalette.ink.opacity(0.7))
                        }
                    }
                    Divider().overlay(AppPalette.accent.opacity(0.15))
                    Toggle(isOn: $reminders) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Task reminders").font(AppType.label(15))
                            Text("A nudge to return to your recovery plan.").font(AppType.body(12)).foregroundStyle(AppPalette.ink.opacity(0.7))
                        }
                    }
                }.tint(AppPalette.accent).padding(20).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 16))
                Label("Notification access is also managed in iPhone Settings.", systemImage: "info.circle")
                    .font(AppType.body(12)).foregroundStyle(AppPalette.ink.opacity(0.7))
                EditorialHeading(number: "PROJECT NOTES", title: "About the app")
                LabeledContent("Edition", value: "Jacksonville edition")
                LabeledContent("Weather data", value: "National Weather Service")
                Text("Photo assessment, recovery tasks and route screening in one place.").font(.system(.body, design: .default))
                Rectangle().frame(height: AppPalette.rule)
                DisclosureGroup("Service connection") {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Access settings for the hosted analysis service.").font(AppType.body(12))
                        SecureField("Service access key", text: $connectionKey)
                            .textInputAutocapitalization(.never).autocorrectionDisabled().padding(12)
                            .overlay(Rectangle().stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                        Button(saved ? "Saved" : "Save connection") {
                            OpenAIService.configure(apiKey: connectionKey.trimmingCharacters(in: .whitespacesAndNewlines))
                            connectionKey = ""; saved = true
                        }.disabled(connectionKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }.padding(.top, 16)
                }.font(AppType.label(14))
            }.padding(20)
        }.background(AppPalette.paper).foregroundStyle(AppPalette.ink).tint(AppPalette.ink)
            .navigationTitle("Preferences").navigationBarTitleDisplayMode(.inline)
    }
}
#Preview { NavigationStack { SettingsView() } }
