import SwiftUI

// MARK: - Chat Message Model

struct ConversationMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let timestamp: Date = Date()

    init(text: String, isUser: Bool) {
        self.text = text
        self.isUser = isUser
    }
}

// MARK: - Chat Bubble

struct ChatBubble: View {
    let message: ConversationMessage

    var body: some View {
        HStack {
            if message.isUser { Spacer() }
            VStack(alignment: message.isUser ? .trailing : .leading) {
                Text(message.text)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(
                                message.isUser ?
                                    AnyShapeStyle(AppPalette.accent) :
                                    AnyShapeStyle(AppPalette.surface)
                            )
                            
                    )
                    .foregroundColor(message.isUser ? .white : .primary)
                    .frame(maxWidth: 280, alignment: message.isUser ? .trailing : .leading)
            }
            if !message.isUser { Spacer() }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 4)
        .id(message.id)
    }
}

// MARK: - FloodAdvisorView
// Context-aware AI chat: injects latest vision result, recovery plan, and flood severity

struct FloodAdvisorView: View {
    @StateObject private var engine = AIRecoveryEngine.shared
    @StateObject private var floodData = FloodDataManager()
    // Reuse LocationManager from FloodAlertMapView so we get the user's real location
    @StateObject private var locationManager = LocationManager()

    @State private var messages: [ConversationMessage] = []
    @State private var currentMessage = ""
    @State private var isLoading = false
    @State private var showRiskPanel = false

    /// Alerts that are actually near the user · used for all risk logic
    private var localAlerts: [FloodZone] {
        floodData.nearbyAlerts
    }

    var body: some View {
        Group {
            VStack(spacing: 0) {
                // Show banner whenever any NOAA data loaded or a prediction exists
                riskBanner

                chatMessagesSection
                    .background(AppPalette.paper)

                inputSection
                    .background(AppPalette.paper)
            }
            .navigationTitle("Recovery advisor")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        messages.removeAll()
                        setupWelcomeMessage()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(.caption, design: .monospaced))
                    }
                }
            }
            .onAppear {
                setupWelcomeMessage()
                // Seed location before fetching so proximity filter runs on first response
                if let loc = locationManager.userLocation {
                    floodData.updateUserLocation(loc)
                }
                floodData.fetchFloodData()
            }
            .onChange(of: locationManager.userLocation) { _, newLocation in
                if let loc = newLocation {
                    floodData.updateUserLocation(loc)
                }
            }
            .sheet(isPresented: $showRiskPanel) {
                JacksonvilleOutlookView()
            }
        }
    }

    // The numerical outlook is calculated from public feeds, never invented by the chat service.
    private var riskBanner: some View {
        Button { showRiskPanel = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "chart.xyaxis.line")
                VStack(alignment: .leading, spacing: 3) {
                    Text("St. Johns flood outlook").font(AppType.label(14))
                    Text("Rain, tide, wind and official alerts").font(AppType.body(11))
                }
                Spacer(); Image(systemName: "arrow.up.right")
            }.foregroundStyle(AppPalette.paper).padding(16).background(AppPalette.ink)
        }.buttonStyle(.plain)
    }

    // MARK: - Chat Messages

    private var chatMessagesSection: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(messages) { message in
                        ChatBubble(message: message)
                    }
                    if isLoading {
                        HStack(spacing: 10) {
                            ProgressView().scaleEffect(0.8)
                            Text("Assistant is thinking...")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(AppPalette.ink)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                    }
                }
                .padding(.vertical, 12)
            }
            .onChange(of: messages.count) { _, _ in
                if let last = messages.last {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
        }
    }

    // MARK: - Input

    private var inputSection: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 12) {
                TextField("Ask about flood recovery...", text: $currentMessage)
                    .font(.system(.body, design: .default))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(AppPalette.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .disabled(isLoading)
                    .onSubmit { if canSend { sendMessage() } }

                Button { sendMessage() } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.system(.title3, design: .default))
                        .foregroundColor(AppPalette.paper)
                        .padding(11)
                        .background(canSend ? AnyShapeStyle(AppPalette.accent.gradient) : AnyShapeStyle(AppPalette.ink))
                        .clipShape(Circle())
                }
                .disabled(!canSend)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private var canSend: Bool {
        !currentMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    // MARK: - Message Handling

    private func setupWelcomeMessage() {
        guard messages.isEmpty else { return }
        var contextLines: [String] = []
        if let v = engine.latestVisionResult {
            contextLines.append("• Damage photo analyzed: \(v.damageType) (\(v.severity) severity)")
        }
        if let p = engine.latestRecoveryPlan {
            contextLines.append("• Recovery plan generated (resilience score: \(p.resilienceScore)/100)")
        }


        let contextSection = contextLines.isEmpty ? "" : "\n\nI have access to your current data:\n\(contextLines.joined(separator: "\n"))\n\nAsk me anything and I'll use this context to give you specific advice."

        let welcome = """
        I'm your flood recovery assistant.

        I can help you with:
        • Specific recovery steps based on your damage analysis
        • Explaining any AI recommendation in plain language
        • Aid program eligibility and application tips
        • Safety guidance and contractor advice\(contextSection)
        """
        messages.append(ConversationMessage(text: welcome, isUser: false))
    }

    private func sendMessage() {
        let text = currentMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        messages.append(ConversationMessage(text: text, isUser: true))
        currentMessage = ""
        isLoading = true

        let maxSeverity = floodData.alerts.max(by: { $0.severity < $1.severity })?.severity ?? 0
        engine.chatWithContext(
            userMessage: text,
            visionResult: engine.latestVisionResult,
            recoveryPlan: engine.latestRecoveryPlan,
            floodSeverity: maxSeverity
        ) { reply in
            isLoading = false
            messages.append(ConversationMessage(text: reply, isUser: false))
        }
    }

    // MARK: - Legacy parsedTask support (kept for compatibility)

    struct ParsedTask {
        let title: String
        let priority: TaskPriority
    }

    private func extractTasks(from text: String) -> [ParsedTask] {
        var tasks: [ParsedTask] = []
        for line in text.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("ADD TASK:") {
                let content = trimmed.replacingOccurrences(of: "ADD TASK:", with: "").trimmingCharacters(in: .whitespaces)
                let parts = content.components(separatedBy: "- priority:")
                if parts.count == 2 {
                    let title = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
                    let priority = TaskPriority(rawValue: parts[1].trimmingCharacters(in: .whitespacesAndNewlines).capitalized) ?? .medium
                    tasks.append(ParsedTask(title: title, priority: priority))
                } else {
                    tasks.append(ParsedTask(title: content, priority: .medium))
                }
            }
        }
        return tasks
    }
}
