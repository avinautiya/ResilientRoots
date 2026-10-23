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
                        RoundedRectangle(cornerRadius: 18)
                            .fill(
                                message.isUser ?
                                    AnyShapeStyle(LinearGradient(
                                        colors: [Color.blue, Color.blue.opacity(0.85)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )) :
                                    AnyShapeStyle(Color(.secondarySystemGroupedBackground))
                            )
                            .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 1)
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
    @State private var isPredictingRisk = false

    /// Alerts that are actually near the user — used for all risk logic
    private var localAlerts: [FloodZone] {
        floodData.nearbyAlerts
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Show banner whenever any NOAA data loaded or a prediction exists
                if !floodData.alerts.isEmpty || engine.latestRiskPrediction != nil {
                    riskBanner
                }

                chatMessagesSection
                    .background(Color(.systemGroupedBackground))

                inputSection
                    .background(Color(.secondarySystemGroupedBackground))
            }
            .navigationTitle("Recovery Assistant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        messages.removeAll()
                        setupWelcomeMessage()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.caption)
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
                riskPredictionSheet
            }
        }
    }

    // MARK: - Risk Banner

    private var riskBanner: some View {
        Button {
            showRiskPanel = true
        } label: {
            HStack(spacing: 10) {
                if engine.isPredictingRisk {
                    ProgressView().scaleEffect(0.8).tint(.white)
                } else if let risk = engine.latestRiskPrediction {
                    Image(systemName: riskIcon(risk.probabilityNext12h))
                        .foregroundColor(.white)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Flood Risk: \(risk.probabilityNext12h)% in 12h")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                        Text(risk.recommendation)
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.9))
                            .lineLimit(1)
                    }
                } else {
                    Image(systemName: "waveform.path.ecg")
                        .foregroundColor(.white)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(floodData.alerts.count) active NOAA flood alerts (\(localAlerts.count) near you)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                        Text("Tap to run AI flood risk prediction")
                            .font(.caption2)
                            .foregroundColor(.white.opacity(0.85))
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(riskBannerColor)
        }
    }

    private var riskBannerColor: Color {
        guard let risk = engine.latestRiskPrediction else { return .blue }
        switch risk.probabilityNext12h {
        case 70...: return .red
        case 40..<70: return .orange
        default: return .blue
        }
    }

    private func riskIcon(_ pct: Int) -> String {
        pct >= 70 ? "exclamationmark.triangle.fill" :
        pct >= 40 ? "cloud.rain.fill" :
        "cloud.drizzle.fill"
    }

    // MARK: - Risk Prediction Sheet

    private var riskPredictionSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            Image(systemName: "brain")
                                .font(.title2)
                                .foregroundColor(.white)
                                .padding(10)
                                .background(Color.blue.gradient)
                                .clipShape(Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text("AI Flood Risk Prediction")
                                    .font(.headline)
                                Text("Powered by NOAA data + GPT-4o-mini reasoning")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        Text("The AI analyzes live NOAA flood alerts, their severity levels, and overlap patterns to estimate short-term flood probability for your area.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(16)

                    // Run prediction button
                    if engine.latestRiskPrediction == nil {
                        Button {
                            Task {
                                await engine.predictFloodRisk(
                                    activeAlerts: localAlerts,
                                    userZip: "77001",
                                    currentSeverity: localAlerts.max(by: { $0.severity < $1.severity })?.severity ?? 0
                                )
                            }
                        } label: {
                            HStack {
                                if engine.isPredictingRisk {
                                    ProgressView().scaleEffect(0.8).tint(.white)
                                    Text("Analyzing nearby NOAA data...")
                                } else {
                                    Image(systemName: "wand.and.stars")
                                    Text("Run AI Risk Prediction")
                                }
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(engine.isPredictingRisk ? AnyShapeStyle(Color.gray) : AnyShapeStyle(Color.blue.gradient))
                            .cornerRadius(14)
                        }
                        .disabled(engine.isPredictingRisk)
                        .padding(.horizontal, 16)
                    }

                    // Risk results
                    if let risk = engine.latestRiskPrediction {
                        riskResultView(risk)
                    }

                    // NOAA alert summary — nearby only
                    if !localAlerts.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Nearby NOAA Alerts (\(localAlerts.count) within 50 km)", systemImage: "antenna.radiowaves.left.and.right")
                                .font(.headline)
                                .foregroundColor(.primary)

                            ForEach(localAlerts.prefix(3)) { alert in
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(alert.severity == 3 ? Color.red :
                                              alert.severity == 2 ? Color.orange : Color.yellow)
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(alert.title)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Text("Severity \(alert.severity)/3 · radius \(Int(alert.radius/1000))km")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(10)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                            }
                        }
                        .padding(16)
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(16)
                    }
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Flood Risk Prediction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showRiskPanel = false }
                }
            }
        }
    }

    private func riskResultView(_ risk: FloodRiskPrediction) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Probability gauges
            HStack(spacing: 20) {
                probabilityGauge(label: "12-hour", pct: risk.probabilityNext12h)
                probabilityGauge(label: "24-hour", pct: risk.probabilityNext24h)
                VStack(spacing: 4) {
                    Text("Confidence")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(risk.confidenceLevel.capitalized)
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(risk.confidenceLevel == "high" ? .green :
                                        risk.confidenceLevel == "medium" ? .orange : .red)
                    Text("level")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            // Recommendation
            HStack(spacing: 8) {
                Image(systemName: "megaphone.fill")
                    .foregroundColor(.blue)
                Text(risk.recommendation)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .padding(12)
            .background(Color.blue.opacity(0.08))
            .cornerRadius(10)

            // Evacuation window
            HStack(spacing: 8) {
                Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                    .foregroundColor(.orange)
                Text("Recommended evacuation window: **\(risk.evacuationWindowHours) hours** before conditions worsen")
                    .font(.caption)
            }

            // Key factors
            VStack(alignment: .leading, spacing: 6) {
                Text("Key factors driving this prediction:")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.secondary)
                ForEach(risk.keyFactors, id: \.self) { factor in
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.blue)
                        Text(factor)
                            .font(.caption)
                    }
                }
            }

            // AI Reasoning (transparent)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "quote.bubble")
                        .font(.caption)
                        .foregroundColor(.purple)
                    Text("AI Reasoning")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.purple)
                }
                Text(risk.aiReasoning)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(10)
                    .background(Color.purple.opacity(0.07))
                    .cornerRadius(8)
            }

            // Re-run button
            Button {
                Task {
                    await engine.predictFloodRisk(
                        activeAlerts: floodData.alerts,
                        userZip: "77001",
                        currentSeverity: floodData.alerts.max(by: { $0.severity < $1.severity })?.severity ?? 0
                    )
                }
            } label: {
                Label(engine.isPredictingRisk ? "Updating..." : "Refresh Prediction", systemImage: "arrow.clockwise")
                    .font(.caption)
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.blue.opacity(0.08))
                    .cornerRadius(10)
            }
            .disabled(engine.isPredictingRisk)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private func probabilityGauge(label: String, pct: Int) -> some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 8)
                    .frame(width: 70, height: 70)
                Circle()
                    .trim(from: 0, to: CGFloat(pct) / 100.0)
                    .stroke(riskGaugeColor(pct).gradient, lineWidth: 8)
                    .frame(width: 70, height: 70)
                    .rotationEffect(.degrees(-90))
                Text("\(pct)%")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(riskGaugeColor(pct))
            }
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }

    private func riskGaugeColor(_ pct: Int) -> Color {
        pct >= 70 ? .red : pct >= 40 ? .orange : .green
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
                                .font(.caption)
                                .foregroundColor(.secondary)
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
                    .font(.body)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 22))
                    .disabled(isLoading)
                    .onSubmit { if canSend { sendMessage() } }

                Button { sendMessage() } label: {
                    Image(systemName: "paperplane.fill")
                        .font(.title3)
                        .foregroundColor(.white)
                        .padding(11)
                        .background(canSend ? AnyShapeStyle(Color.blue.gradient) : AnyShapeStyle(Color.gray.opacity(0.4)))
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
        if let r = engine.latestRiskPrediction {
            contextLines.append("• Flood risk: \(r.probabilityNext12h)% in next 12 hours")
        }

        let contextSection = contextLines.isEmpty ? "" : "\n\nI have access to your current data:\n\(contextLines.joined(separator: "\n"))\n\nAsk me anything and I'll use this context to give you specific advice."

        let welcome = """
        I'm your AI flood recovery assistant, powered by GPT-4o-mini.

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
