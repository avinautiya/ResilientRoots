import SwiftUI
import PhotosUI

// MARK: - AI Flood Damage Intelligence View
// Primary mode: live camera tap-to-scan (LiveFloodScannerView)
// After scan → MobileNetV2 (CoreML) + GPT-4o-mini Vision → DamageVisionResult → Recovery Plan

struct AIFloodDamageView: View {
    @StateObject private var engine = AIRecoveryEngine.shared
    @ObservedObject private var financialService = FinancialAssistanceService.shared

    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var showPhotoPicker = false
    @State private var showScanner = false
    @State private var showRecoveryPlan = false
    @State private var showExplanation = false
    @State private var explanationText = ""
    @State private var explanationTarget = ""

    // Inputs for recovery plan
    @State private var propertyType: PropertyType = .singleFamily
    @State private var floodSeverity: FloodSeverity = .moderate
    @State private var userZip = "77001"
    @State private var hasInsurance = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    headerBanner
                    liveScannerCTA
                    photoAnalysisSection
                    if let result = engine.latestVisionResult {
                        visionResultCard(result)
                        recoveryPlanTrigger(result)
                    }
                    if let plan = engine.latestRecoveryPlan {
                        recoveryPlanCard(plan)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
            .navigationTitle("AI Damage Intelligence")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(.systemGroupedBackground))
            .sheet(isPresented: $showExplanation) {
                explanationSheet
            }
            .fullScreenCover(isPresented: $showScanner) {
                ZStack(alignment: .topLeading) {
                    LiveFloodScannerView { capturedImage in
                        selectedImage = capturedImage
                        Task { await engine.analyzePhoto(capturedImage) }
                    }
                    Button(action: { showScanner = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                            .shadow(radius: 4)
                            .padding(20)
                    }
                }
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Live Scanner CTA Card

    private var liveScannerCTA: some View {
        Button(action: { showScanner = true }) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [Color.blue.opacity(0.85), Color.cyan.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 64, height: 64)
                    VStack(spacing: 2) {
                        Image(systemName: "camera.viewfinder")
                            .font(.title2)
                            .foregroundColor(.white)
                        Text("LIVE")
                            .font(.system(size: 9, weight: .black))
                            .foregroundColor(.white.opacity(0.9))
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("FloodScan — Live Room Scanner")
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text("Point camera, tap any object to instantly assess flood damage risk")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        scanFeatureTag("Vision AI")
                        scanFeatureTag("GPT-4o-mini")
                        scanFeatureTag("Real-time")
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(16)
            .shadow(color: .blue.opacity(0.12), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    private func scanFeatureTag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(.blue)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(Color.blue.opacity(0.1))
            .cornerRadius(5)
    }

    // MARK: - Header

    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "brain")
                    .font(.title2)
                    .foregroundColor(.white)
                    .padding(10)
                    .background(Color.blue.gradient)
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("AI Damage Intelligence")
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text("Vision AI + Personalized Recovery Planning")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }
            Text("Tap objects in the live camera scanner to instantly assess flood damage risk, or upload a photo below for a full personalized recovery plan.")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.top, 2)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    // MARK: - Photo Analysis Section

    private var photoAnalysisSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Or Upload a Damage Photo", systemImage: "photo.badge.plus")
                .font(.headline)
                .foregroundColor(.primary)

            // Photo preview / upload area
            ZStack {
                if let image = selectedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(.systemGray6))
                        .frame(height: 220)
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 44))
                            .foregroundColor(.blue)
                        Text("Tap to upload a damage photo")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text("MobileNetV2 + GPT-4o-mini Vision")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .onTapGesture { showPhotoPicker = true }
            .photosPicker(isPresented: $showPhotoPicker, selection: $selectedItem, matching: .images)
            .onChange(of: selectedItem) { _, newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        selectedImage = image
                        await engine.analyzePhoto(image)
                    }
                }
            }

            // Analysis pipeline indicator
            if engine.isAnalyzingImage {
                analysisProgressView
            } else if selectedImage != nil && engine.latestVisionResult == nil {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(.blue)
                    Text("Tap the image above to upload a photo for analysis.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Context inputs
            contextInputSection
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var analysisProgressView: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(0.9)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Analyzing damage...")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text("Stage 1: MobileNetV2 on-device → Stage 2: GPT-4o-mini Vision")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(12)
            .background(Color.blue.opacity(0.08))
            .cornerRadius(10)
        }
    }

    private var contextInputSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Property Context")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Property Type")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Picker("", selection: $propertyType) {
                        ForEach(PropertyType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Flood Severity")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Picker("", selection: $floodSeverity) {
                        ForEach(FloodSeverity.allCases, id: \.self) { sev in
                            Text(sev.rawValue).tag(sev)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ZIP Code")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextField("ZIP", text: $userZip)
                        .keyboardType(.numberPad)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                        .frame(width: 100)
                }

                Toggle("Has Insurance", isOn: $hasInsurance)
                    .font(.caption)
                    .toggleStyle(.switch)
            }
        }
    }

    // MARK: - Vision Result Card

    private func visionResultCard(_ result: DamageVisionResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Vision Analysis Results", systemImage: "eye.fill")
                    .font(.headline)
                Spacer()
                confidenceBadge(result.confidence)
            }

            // CoreML → GPT pipeline badge
            if let label = result.coreMLLabel {
                HStack(spacing: 6) {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.caption)
                        .foregroundColor(.purple)
                    Text("On-device: \(label)")
                        .font(.caption)
                        .foregroundColor(.purple)
                    Image(systemName: "arrow.right")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Image(systemName: "cloud.fill")
                        .font(.caption)
                        .foregroundColor(.blue)
                    Text("GPT-4o-mini refined")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.purple.opacity(0.08))
                .cornerRadius(8)
            }

            // Main damage info
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    infoRow(label: "Damage Type", value: result.damageType)
                    infoRow(label: "Severity", value: result.severity.capitalized, color: severityColor(result.severity))
                    infoRow(label: "Repair Urgency", value: result.urgencyLabel)
                }
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    infoRow(label: "Est. Cost", value: "$\(result.estimatedCostMin.formatted())–$\(result.estimatedCostMax.formatted())")
                    infoRow(label: "Areas", value: result.affectedCategories.count == 1 ?
                            result.affectedCategories[0].capitalized :
                            "\(result.affectedCategories.count) areas")
                }
            }

            // AI Reasoning (transparent)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "quote.bubble")
                        .font(.caption)
                        .foregroundColor(.blue)
                    Text("AI Reasoning")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                    Spacer()
                    Button("Why this?") {
                        explanationTarget = "Photo Damage Assessment"
                        engine.explainDecision(
                            context: "Flood damage photo showing \(result.damageType)",
                            decision: result.reasoning
                        ) { explanation in
                            explanationText = explanation
                            showExplanation = true
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
                Text(result.reasoning)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(10)
                    .background(Color.blue.opacity(0.06))
                    .cornerRadius(8)
            }

            // Safety concerns
            if !result.safetyConcerns.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Safety Concerns", systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                    ForEach(result.safetyConcerns, id: \.self) { concern in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 5))
                                .foregroundColor(.orange)
                                .padding(.top, 5)
                            Text(concern)
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                    }
                }
                .padding(12)
                .background(Color.orange.opacity(0.08))
                .cornerRadius(10)
            }

            // Immediate actions
            if !result.immediateActions.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Immediate Actions", systemImage: "bolt.fill")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                    ForEach(Array(result.immediateActions.enumerated()), id: \.offset) { i, action in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(i + 1).")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.green)
                                .frame(width: 16)
                            Text(action)
                                .font(.caption)
                                .foregroundColor(.primary)
                        }
                    }
                }
                .padding(12)
                .background(Color.green.opacity(0.08))
                .cornerRadius(10)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    // MARK: - Recovery Plan Trigger

    private func recoveryPlanTrigger(_ result: DamageVisionResult) -> some View {
        VStack(spacing: 12) {
            Label("Step 2 — Generate Recovery Plan", systemImage: "list.bullet.clipboard")
                .font(.headline)
                .foregroundColor(.primary)

            Text("AI will synthesize your damage analysis, property type, flood severity, and financial situation into a personalized step-by-step recovery plan with resilience score.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task {
                    await engine.generateRecoveryPlan(
                        propertyType: propertyType.rawValue,
                        floodSeverity: floodSeverity.rawValue,
                        zip: userZip,
                        damageCategories: result.affectedCategories,
                        totalCostMin: result.estimatedCostMin,
                        totalCostMax: result.estimatedCostMax,
                        hasInsurance: hasInsurance,
                        visionResult: result
                    )
                }
            } label: {
                HStack {
                    if engine.isGeneratingPlan {
                        ProgressView()
                            .scaleEffect(0.8)
                            .tint(.white)
                        Text("Generating Plan...")
                    } else {
                        Image(systemName: "wand.and.stars")
                        Text("Generate AI Recovery Plan")
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(engine.isGeneratingPlan ? AnyShapeStyle(Color.gray) : AnyShapeStyle(Color.blue.gradient))
                .cornerRadius(14)
            }
            .disabled(engine.isGeneratingPlan)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    // MARK: - Recovery Plan Card

    private func recoveryPlanCard(_ plan: RecoveryPlan) -> some View {
        VStack(alignment: .leading, spacing: 16) {

            // Header
            HStack {
                Label("AI Recovery Plan", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                Text("~\(plan.estimatedRecoveryDays) days")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.systemGray5))
                    .cornerRadius(8)
            }

            // Resilience Score
            resilienceScoreView(plan)

            // AI Explanation (Responsible AI section)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "brain.head.profile")
                        .font(.caption)
                        .foregroundColor(.purple)
                    Text("How the AI made this plan")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.purple)
                    Spacer()
                    Button("Learn more") {
                        explanationTarget = "Recovery Plan"
                        explanationText = plan.aiExplanation + "\n\nThis plan was generated by GPT-4o-mini using your damage photo analysis, NOAA flood data, property information, and financial context. All cost estimates are ranges based on industry averages and may vary by contractor."
                        showExplanation = true
                    }
                    .font(.caption)
                    .foregroundColor(.purple)
                }
                Text(plan.aiExplanation)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(10)
                    .background(Color.purple.opacity(0.07))
                    .cornerRadius(8)
            }

            // Priority Actions
            VStack(alignment: .leading, spacing: 8) {
                Text("Priority Actions")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                ForEach(plan.priorityActions.prefix(6)) { action in
                    priorityActionRow(action)
                }
            }

            // Financial Strategy
            VStack(alignment: .leading, spacing: 6) {
                Label("Financial Strategy", systemImage: "dollarsign.circle.fill")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
                Text(plan.financialStrategy)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(10)
                    .background(Color.green.opacity(0.07))
                    .cornerRadius(8)
            }

            // Aid Matches
            if !plan.topAidMatches.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("AI Aid Matches", systemImage: "person.badge.shield.checkmark")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                    ForEach(plan.topAidMatches) { match in
                        aidMatchRow(match)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    // MARK: - Resilience Score View

    private func resilienceScoreView(_ plan: RecoveryPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Resilience Score")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("Based on structural, financial, community & preparedness")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                Spacer()
                ZStack {
                    Circle()
                        .stroke(Color(.systemGray5), lineWidth: 6)
                        .frame(width: 64, height: 64)
                    Circle()
                        .trim(from: 0, to: CGFloat(plan.resilienceScore) / 100.0)
                        .stroke(resilienceColor(plan.resilienceScore).gradient, lineWidth: 6)
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(-90))
                    Text("\(plan.resilienceScore)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(resilienceColor(plan.resilienceScore))
                }
            }

            // Breakdown bars
            let bd = plan.resilienceBreakdown
            HStack(spacing: 8) {
                miniScoreBar(label: "Structural", score: bd.structuralScore, max: 25, color: .blue)
                miniScoreBar(label: "Financial", score: bd.financialScore, max: 25, color: .green)
                miniScoreBar(label: "Community", score: bd.communityScore, max: 25, color: .purple)
                miniScoreBar(label: "Prepared", score: bd.preparednessScore, max: 25, color: .orange)
            }

            if !bd.weaknesses.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weaknesses to address:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                    ForEach(bd.weaknesses.prefix(3), id: \.self) { w in
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(.orange)
                            Text(w)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }

    // MARK: - Priority Action Row

    private func priorityActionRow(_ action: PriorityAction) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(categoryColor(action.category).opacity(0.15))
                    .frame(width: 32, height: 32)
                Text("\(action.rank)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(categoryColor(action.category))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(action.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(action.rationale)
                    .font(.caption)
                    .foregroundColor(.secondary)
                HStack(spacing: 8) {
                    Label(urgencyLabel(action.urgencyHours), systemImage: "clock")
                        .font(.caption2)
                        .foregroundColor(urgencyColor(action.urgencyHours))
                    if action.estimatedCostMin > 0 {
                        Label("$\(action.estimatedCostMin.formatted())–$\(action.estimatedCostMax.formatted())", systemImage: "dollarsign")
                            .font(.caption2)
                            .foregroundColor(.green)
                    }
                }
            }

            Spacer()

            Button {
                explanationTarget = action.title
                engine.explainDecision(
                    context: "Priority rank \(action.rank) recovery action",
                    decision: action.title + ": " + action.rationale
                ) { text in
                    explanationText = text
                    showExplanation = true
                }
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
        }
        .padding(10)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }

    // MARK: - Aid Match Row

    private func aidMatchRow(_ match: AidMatch) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // Match score gauge
            ZStack {
                Circle()
                    .trim(from: 0, to: match.matchScore)
                    .stroke(Color.blue.gradient, lineWidth: 4)
                    .frame(width: 38, height: 38)
                    .rotationEffect(.degrees(-90))
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 4)
                    .frame(width: 38, height: 38)
                Text("\(Int(match.matchScore * 100))%")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.blue)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(match.programName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(match.matchReason)
                    .font(.caption)
                    .foregroundColor(.secondary)
                HStack(spacing: 8) {
                    Text(match.estimatedAmount)
                        .font(.caption2)
                        .foregroundColor(.green)
                    Text(match.urgencyLevel)
                        .font(.caption2)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(4)
                }
            }
        }
        .padding(10)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }

    // MARK: - Explanation Sheet (Responsible AI)

    private var explanationSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        Image(systemName: "brain.head.profile")
                            .font(.title2)
                            .foregroundColor(.purple)
                            .padding(10)
                            .background(Color.purple.opacity(0.1))
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Why this recommendation?")
                                .font(.headline)
                            Text(explanationTarget)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }

                    Divider()

                    Text(explanationText)
                        .font(.body)
                        .foregroundColor(.primary)

                    Divider()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("About this AI")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                        Text("Recommendations are generated by GPT-4o-mini using your photo (analyzed via MobileNetV2 + GPT vision), NOAA flood alert data, and the information you provided. Cost estimates are statistical ranges, not quotes. Always consult a licensed contractor for accurate assessments.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(12)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
                .padding(20)
            }
            .navigationTitle("AI Explanation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showExplanation = false }
                }
            }
        }
    }

    // MARK: - Helper Views

    private func confidenceBadge(_ confidence: Double) -> some View {
        let pct = Int(confidence * 100)
        return Text("\(pct)% confidence")
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(confidence > 0.7 ? .green : confidence > 0.4 ? .orange : .red)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background((confidence > 0.7 ? Color.green : confidence > 0.4 ? Color.orange : Color.red).opacity(0.1))
            .cornerRadius(8)
    }

    private func infoRow(label: String, value: String, color: Color = .primary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(color)
        }
    }

    private func miniScoreBar(label: String, score: Int, max: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(score)")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(color)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemGray5)).frame(height: 6)
                    Capsule().fill(color.gradient)
                        .frame(width: geo.size.width * CGFloat(score) / CGFloat(max), height: 6)
                }
            }
            .frame(height: 6)
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Color/Label Helpers

    private func severityColor(_ severity: String) -> Color {
        switch severity.lowercased() {
        case "catastrophic": return .red
        case "severe":       return .orange
        case "moderate":     return .yellow
        default:             return .green
        }
    }

    private func resilienceColor(_ score: Int) -> Color {
        switch score {
        case 0..<40:  return .red
        case 40..<65: return .orange
        case 65..<80: return .yellow
        default:      return .green
        }
    }

    private func categoryColor(_ category: String) -> Color {
        switch category.lowercased() {
        case "safety":    return .red
        case "financial": return .green
        case "community": return .purple
        default:          return .blue
        }
    }

    private func urgencyLabel(_ hours: Int) -> String {
        switch hours {
        case 0..<4:   return "Immediate"
        case 4..<24:  return "Within 24h"
        case 24..<72: return "48–72 hours"
        default:      return "Within a week"
        }
    }

    private func urgencyColor(_ hours: Int) -> Color {
        hours < 24 ? .red : hours < 72 ? .orange : .secondary
    }
}
