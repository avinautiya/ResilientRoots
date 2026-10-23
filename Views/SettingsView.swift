import SwiftUI

struct SettingsView: View {
    @AppStorage("enableFloodNotifications") private var enableFloodNotifications = true
    @AppStorage("enableChecklistNotifications") private var enableChecklistNotifications = true

    // API key is stored in UserDefaults under "openai_api_key" (not in source code)
    @State private var apiKeyInput: String = ""
    @State private var showAPIKey = false
    @State private var apiKeySaved = false

    var body: some View {
        NavigationView {
            Form {
                // MARK: - AI Configuration
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("OpenAI API Key", systemImage: "key.fill")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        Text("Required for AI damage analysis, recovery planning, and flood risk prediction. Your key is stored locally on this device only.")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        HStack {
                            Group {
                                if showAPIKey {
                                    TextField("sk-proj-...", text: $apiKeyInput)
                                } else {
                                    SecureField("sk-proj-...", text: $apiKeyInput)
                                }
                            }
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.system(.caption, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)

                            Button {
                                showAPIKey.toggle()
                            } label: {
                                Image(systemName: showAPIKey ? "eye.slash" : "eye")
                                    .foregroundColor(.secondary)
                            }
                        }

                        Button {
                            let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            OpenAIService.configure(apiKey: trimmed)
                            apiKeySaved = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                apiKeySaved = false
                            }
                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        } label: {
                            HStack {
                                Image(systemName: apiKeySaved ? "checkmark.circle.fill" : "square.and.arrow.down")
                                    .foregroundColor(apiKeySaved ? .green : .blue)
                                Text(apiKeySaved ? "Saved!" : "Save API Key")
                                    .fontWeight(.medium)
                                    .foregroundColor(apiKeySaved ? .green : .blue)
                            }
                            .font(.subheadline)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("AI Configuration")
                } footer: {
                    Text("Get your API key at platform.openai.com. The app uses gpt-4o-mini for vision analysis, recovery planning, and flood risk prediction.")
                        .font(.caption)
                }

                // MARK: - Notifications
                Section(header: Text("Notifications")) {
                    Toggle("Flood Alerts", isOn: $enableFloodNotifications)
                    Toggle("Recovery Checklist Reminders", isOn: $enableChecklistNotifications)
                }

                // MARK: - About
                Section(header: Text("About")) {
                    HStack {
                        Text("AI Model")
                        Spacer()
                        Text("GPT-4o-mini + MobileNetV2")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Flood Data")
                        Spacer()
                        Text("NOAA Weather Alerts API")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Routing")
                        Spacer()
                        Text("Apple MapKit")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("2.0 — MIT RAISE Edition")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                // Load saved key for display (masked)
                apiKeyInput = AIConfig.apiKey
            }
        }
    }
}
