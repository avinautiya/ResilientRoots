import SwiftUI
import PhotosUI

// MARK: - AI Flood Damage Intelligence View
// Primary mode: live camera tap-to-scan (LiveFloodScannerView)
// After scan → MobileNetV2 (CoreML) + GPT-4o-mini Vision → DamageVisionResult → Recovery Plan

struct AIFloodDamageView: View {
    @StateObject private var engine = AIRecoveryEngine.shared
    @ObservedObject private var financialService = FinancialAssistanceService.shared

    @State private var showingLocalAssessment = false
    @State private var photoRequestID = UUID()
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
    @State private var userZip = "32207"
    @State private var hasInsurance = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    headerBanner
                    liveScannerCTA
                    photoAnalysisSection
                    if showingLocalAssessment {
                        PhotoRecoveryAssessmentView().id(photoRequestID)
                    }
                    if !showingLocalAssessment, let result = engine.latestVisionResult {
                        visionResultCard(result)
                        recoveryPlanTrigger(result)
                    }
                    if !showingLocalAssessment, let plan = engine.latestRecoveryPlan {
                        recoveryPlanCard(plan)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 40)
            }
            .navigationTitle("Photo assessment")
            .navigationBarTitleDisplayMode(.inline)
            .background(AppPalette.paper)
            .sheet(isPresented: $showExplanation) {
                explanationSheet
            }
            .fullScreenCover(isPresented: $showScanner) {
                ZStack(alignment: .topLeading) {
                    LiveFloodScannerView { capturedImage in
                        selectedImage = capturedImage
                        photoRequestID = UUID()
                        showingLocalAssessment = true
                    }
                    Button(action: { showScanner = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(.title, design: .default))
                            .foregroundColor(AppPalette.paper)
                            
                            .padding(20)
                    }
                }
            }
        }
    }

    // MARK: - Live Scanner CTA Card

    private var liveScannerCTA: some View {
        Button { showScanner = true } label: {
            HStack(spacing: 16) {
                Image(systemName: "camera.viewfinder").font(.system(size: 32, weight: .light))
                    .frame(width: 60, height: 64).background(AppPalette.paper.opacity(0.1), in: RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 5) {
                    Text("Take a closer look").font(AppType.heading(21))
                    Text("Open the camera to record visible damage.").font(AppType.body(12)).foregroundStyle(AppPalette.paper.opacity(0.8))
                }.frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.up.right").font(.subheadline.bold())
            }.foregroundStyle(AppPalette.paper).padding(18)
                .background(AppPalette.ink, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
    }

    private func scanFeatureTag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(AppPalette.accent)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(AppPalette.paper)
            .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - Header

    private var headerBanner: some View {
        VStack(alignment: .leading, spacing: 16) {
            EditorialHeading(number: "02 / PHOTO RECORD", title: "Damage assessment")
            Text("A photo is a starting point. Review what the assessment finds before using it in your recovery plan.")
                .font(.system(.body, design: .default)).foregroundStyle(AppPalette.ink)
        }.padding(.top, 18)
    }

    // MARK: - Photo Analysis Section

    private var photoAnalysisSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Upload a photograph", systemImage: "photo.badge.plus")
                .font(.system(.headline, design: .default))
                .foregroundColor(AppPalette.ink)

            Button {
                photoRequestID = UUID()
                selectedImage = UIImage(named: "FloodAssessmentExample")
                showingLocalAssessment = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "play.rectangle.fill").font(.title2)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Use saved flood photo").font(AppType.label(14))
                        Text("Open your photo and build a recovery plan").font(AppType.body(11))
                    }
                    Spacer(); Image(systemName: "arrow.up.right")
                }.padding(14).foregroundStyle(AppPalette.ink)
                    .background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 12))
            }.buttonStyle(.plain)

            // Photo preview / upload area
            ZStack {
                if let image = selectedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 172)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppPalette.accentSurface)
                        .frame(height: 172)
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 44))
                            .foregroundColor(AppPalette.accent)
                        Text("Choose a damage photograph")
                            .font(.system(.subheadline, design: .default))
                            .foregroundColor(AppPalette.ink)
                        Text("Image-based damage assessment")
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundColor(AppPalette.accent)
                    }
                }
            }
            .onTapGesture { showPhotoPicker = true }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(selectedImage == nil ? "Choose damage photograph" : "Replace damage photograph")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { showPhotoPicker = true }
            .photosPicker(isPresented: $showPhotoPicker, selection: $selectedItem, matching: .images)
            .onChange(of: selectedItem) { _, newItem in
                let request = UUID(); photoRequestID = request
                Task { @MainActor in
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data), photoRequestID == request {
                        selectedImage = image
                        showingLocalAssessment = true
                    }
                }
            }

            // Analysis pipeline indicator
            if showingLocalAssessment {
                Label("Photo attached · stored in this session", systemImage: "info.circle").font(AppType.label(11)).foregroundStyle(AppPalette.accent)
            } else if engine.isAnalyzingImage {
                analysisProgressView
            } else if selectedImage != nil && engine.latestVisionResult == nil {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundColor(AppPalette.accent)
                    Text("Tap the image above to upload a photo for analysis.")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                }
            }

            // Context inputs
            if !showingLocalAssessment { contextInputSection }
        }
        .padding(16)
        .background(AppPalette.surface)
        .cornerRadius(16)
    }

    private var analysisProgressView: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(0.9)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Analyzing damage...")
                        .font(.system(.subheadline, design: .default))
                        .fontWeight(.medium)
                    Text("Image classification followed by contextual assessment")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                }
            }
            .padding(12)
            .background(AppPalette.paper)
            .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
        }
    }

    private var contextInputSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Property Context")
                .font(.system(.subheadline, design: .default))
                .fontWeight(.semibold)
                .foregroundColor(AppPalette.ink)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Property Type")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Picker("", selection: $propertyType) {
                        ForEach(PropertyType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Flood Severity")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Picker("", selection: $floodSeverity) {
                        ForEach(FloodSeverity.allCases, id: \.self) { sev in
                            Text(sev.rawValue).tag(sev)
                        }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                }
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ZIP Code")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    TextField("ZIP", text: $userZip)
                        .keyboardType(.numberPad)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(AppPalette.paper)
                        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                        .frame(width: 100)
                }

                Toggle("Has Insurance", isOn: $hasInsurance)
                    .font(.system(.caption, design: .monospaced))
                    .toggleStyle(.switch)
            }
        }
    }

    // MARK: - Vision Result Card

    private func visionResultCard(_ result: DamageVisionResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Vision Analysis Results", systemImage: "eye.fill")
                    .font(.system(.headline, design: .default))
                Spacer()
                confidenceBadge(result.confidence)
            }

            // CoreML → GPT pipeline badge
            if let label = result.coreMLLabel {
                HStack(spacing: 6) {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Text("On-device: \(label)")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Image(systemName: "arrow.right")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Image(systemName: "cloud.fill")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.accent)
                    Text("Photo assessment")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.accent)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(AppPalette.paper)
                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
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
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.accent)
                    Text("AI Reasoning")
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.semibold)
                        .foregroundColor(AppPalette.accent)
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
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.accent)
                }
                Text(result.reasoning)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
                    .padding(10)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }

            // Safety concerns
            if !result.safetyConcerns.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Safety Concerns", systemImage: "exclamationmark.triangle.fill")
                        .font(.system(.subheadline, design: .default))
                        .fontWeight(.semibold)
                        .foregroundColor(AppPalette.ink)
                    ForEach(result.safetyConcerns, id: \.self) { concern in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 5))
                                .foregroundColor(AppPalette.ink)
                                .padding(.top, 5)
                            Text(concern)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(AppPalette.ink)
                        }
                    }
                }
                .padding(12)
                .background(AppPalette.paper)
                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }

            // Immediate actions
            if !result.immediateActions.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Immediate Actions", systemImage: "bolt.fill")
                        .font(.system(.subheadline, design: .default))
                        .fontWeight(.semibold)
                        .foregroundColor(AppPalette.ink)
                    ForEach(Array(result.immediateActions.enumerated()), id: \.offset) { i, action in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(i + 1).")
                                .font(.system(.caption, design: .monospaced))
                                .fontWeight(.bold)
                                .foregroundColor(AppPalette.ink)
                                .frame(width: 16)
                            Text(action)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(AppPalette.ink)
                        }
                    }
                }
                .padding(12)
                .background(AppPalette.paper)
                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }
        }
        .padding(16)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - Recovery Plan Trigger

    private func recoveryPlanTrigger(_ result: DamageVisionResult) -> some View {
        VStack(spacing: 12) {
            Label("Step 2 · Generate Recovery Plan", systemImage: "list.bullet.clipboard")
                .font(.system(.headline, design: .default))
                .foregroundColor(AppPalette.ink)

            Text("AI will synthesize your damage analysis, property type, flood severity, and financial situation into a personalized step-by-step recovery plan with resilience score.")
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(AppPalette.ink)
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
                .font(.system(.headline, design: .default))
                .foregroundColor(AppPalette.paper)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(engine.isGeneratingPlan ? AnyShapeStyle(AppPalette.ink) : AnyShapeStyle(AppPalette.accent.gradient))
                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }
            .disabled(engine.isGeneratingPlan)
        }
        .padding(16)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - Recovery Plan Card

    private func recoveryPlanCard(_ plan: RecoveryPlan) -> some View {
        VStack(alignment: .leading, spacing: 16) {

            // Header
            HStack {
                Label("AI Recovery Plan", systemImage: "checkmark.seal.fill")
                    .font(.system(.headline, design: .default))
                    .foregroundColor(AppPalette.ink)
                Spacer()
                Text("~\(plan.estimatedRecoveryDays) days")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }

            // Resilience Score
            resilienceScoreView(plan)

            // AI Explanation (Responsible AI section)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "brain.head.profile")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Text("How the AI made this plan")
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.semibold)
                        .foregroundColor(AppPalette.ink)
                    Spacer()
                    Button("Learn more") {
                        explanationTarget = "Recovery Plan"
                        explanationText = plan.aiExplanation + "\n\nThis recovery plan was generated using your damage photo analysis, NOAA flood data, property information, and financial context. All cost estimates are ranges based on industry averages and may vary by contractor."
                        showExplanation = true
                    }
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
                }
                Text(plan.aiExplanation)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
                    .padding(10)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }

            // Priority Actions
            VStack(alignment: .leading, spacing: 8) {
                Text("Priority Actions")
                    .font(.system(.subheadline, design: .default))
                    .fontWeight(.semibold)

                ForEach(plan.priorityActions.prefix(6)) { action in
                    priorityActionRow(action)
                }
            }

            // Financial Strategy
            VStack(alignment: .leading, spacing: 6) {
                Label("Financial Strategy", systemImage: "dollarsign.circle.fill")
                    .font(.system(.subheadline, design: .default))
                    .fontWeight(.semibold)
                    .foregroundColor(AppPalette.ink)
                Text(plan.financialStrategy)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
                    .padding(10)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }

            // Aid Matches
            if !plan.topAidMatches.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("AI Aid Matches", systemImage: "person.badge.shield.checkmark")
                        .font(.system(.subheadline, design: .default))
                        .fontWeight(.semibold)
                        .foregroundColor(AppPalette.accent)
                    ForEach(plan.topAidMatches) { match in
                        aidMatchRow(match)
                    }
                }
            }
        }
        .padding(16)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - Resilience Score View

    private func resilienceScoreView(_ plan: RecoveryPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Resilience Score")
                        .font(.system(.subheadline, design: .default))
                        .fontWeight(.semibold)
                    Text("Based on structural, financial, community & preparedness")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                }
                Spacer()
                ZStack {
                    Circle()
                        .stroke(AppPalette.paper, lineWidth: 6)
                        .frame(width: 64, height: 64)
                    Circle()
                        .trim(from: 0, to: CGFloat(plan.resilienceScore) / 100.0)
                        .stroke(resilienceColor(plan.resilienceScore).gradient, lineWidth: 6)
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(-90))
                    Text("\(plan.resilienceScore)")
                        .font(AppType.heading(18))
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
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.semibold)
                        .foregroundColor(AppPalette.ink)
                    ForEach(bd.weaknesses.prefix(3), id: \.self) { w in
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 10))
                                .foregroundColor(AppPalette.ink)
                            Text(w)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(AppPalette.ink)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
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
                    .font(.system(.subheadline, design: .default))
                    .fontWeight(.medium)
                Text(action.rationale)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
                HStack(spacing: 8) {
                    Label(urgencyLabel(action.urgencyHours), systemImage: "clock")
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(urgencyColor(action.urgencyHours))
                    if action.estimatedCostMin > 0 {
                        Label("$\(action.estimatedCostMin.formatted())–$\(action.estimatedCostMax.formatted())", systemImage: "dollarsign")
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundColor(AppPalette.ink)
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
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.accent)
            }
        }
        .padding(10)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - Aid Match Row

    private func aidMatchRow(_ match: AidMatch) -> some View {
        HStack(alignment: .top, spacing: 12) {
            // Match score gauge
            ZStack {
                Circle()
                    .trim(from: 0, to: match.matchScore)
                    .stroke(AppPalette.accent.gradient, lineWidth: 4)
                    .frame(width: 38, height: 38)
                    .rotationEffect(.degrees(-90))
                Circle()
                    .stroke(AppPalette.paper, lineWidth: 4)
                    .frame(width: 38, height: 38)
                Text("\(Int(match.matchScore * 100))%")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(AppPalette.accent)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(match.programName)
                    .font(.system(.subheadline, design: .default))
                    .fontWeight(.medium)
                Text(match.matchReason)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
                HStack(spacing: 8) {
                    Text(match.estimatedAmount)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Text(match.urgencyLevel)
                        .font(.system(.caption2, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppPalette.paper)
                        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                }
            }
        }
        .padding(10)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - Explanation Sheet (Responsible AI)

    private var explanationSheet: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(.title2, design: .default))
                            .foregroundColor(AppPalette.ink)
                            .padding(10)
                            .background(AppPalette.paper)
                            .clipShape(Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Why this recommendation?")
                                .font(.system(.headline, design: .default))
                            Text(explanationTarget)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(AppPalette.ink)
                        }
                    }

                    Divider()

                    Text(explanationText)
                        .font(.system(.body, design: .default))
                        .foregroundColor(AppPalette.ink)

                    Divider()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("About this AI")
                            .font(.system(.caption, design: .monospaced))
                            .fontWeight(.semibold)
                            .foregroundColor(AppPalette.ink)
                        Text("Recommendations use your photo assessment, weather alerts and the information you provided. Cost estimates are statistical ranges, not quotes. Always consult a licensed contractor for accurate assessments.")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(AppPalette.ink)
                    }
                    .padding(12)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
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
            .font(.system(.caption, design: .monospaced))
            .fontWeight(.semibold)
            .foregroundColor(confidence > 0.7 ? .green : confidence > 0.4 ? .orange : .red)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background((confidence > 0.7 ? AppPalette.ink : confidence > 0.4 ? AppPalette.ink : AppPalette.ink).opacity(0.1))
            .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    private func infoRow(label: String, value: String, color: Color = .primary) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(AppPalette.ink)
            Text(value)
                .font(.system(.caption, design: .monospaced))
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
                    RoundedRectangle(cornerRadius: 8).fill(AppPalette.paper).frame(height: 6)
                    RoundedRectangle(cornerRadius: 8).fill(color.gradient)
                        .frame(width: geo.size.width * CGFloat(score) / CGFloat(max), height: 6)
                }
            }
            .frame(height: 6)
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(AppPalette.ink)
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

// Offline decision support: priorities and budget categories follow confirmed observations.
private struct PhotoRecoveryAssessmentView: View {
    @State private var standingWater = false
    @State private var affectedFinishes = false
    @State private var affectedBelongings = false
    @State private var showPlan = false
    @State private var roomArea = 250.0
    private var hasObservations: Bool { standingWater || affectedFinishes || affectedBelongings }
    private var observations: [String] {
        var items: [String] = []
        if standingWater { items.append("Standing water visible in the room") }
        if affectedFinishes { items.append("Water contact with flooring, walls or trim") }
        if affectedBelongings { items.append("Furniture or belongings affected") }
        return items
    }
    private var steps: [(String, String)] {
        var items: [(String,String)] = []
        if standingWater {
            items.append(("Arrange an electrical safety check", "Keep out of standing water. Do not operate electrical equipment from wet areas. Arrange a qualified inspection before power is restored."))
        }
        items.append(("Preserve the damage record", "When access is confirmed safe, photograph the room and individual items before disposal. Keep dates, item descriptions and receipts together."))
        if affectedFinishes {
            items.append(("Have affected materials inspected", "Ask a restoration professional to assess flooring, wall finishes and concealed moisture before deciding what can be retained or replaced."))
        }
        if affectedBelongings {
            items.append(("Build an inventory of belongings", "Record affected furniture and other possessions individually. Add approximate age, purchase details and photographs where available."))
        }
        if standingWater {
            items.append(("Arrange water removal and drying", "Request an on-site restoration assessment. Keep professional moisture readings with the room record to follow drying over time."))
        }
        items.append(("Contact your insurer", "Ask what records are needed, which repairs need approval and how to preserve supporting documentation."))
        return items
    }
    private var allowances: [(String, Int, Int)] {
        var items: [(String,Int,Int)] = []
        if standingWater { items += [("Cleanup",800,1800),("Drying",500,1400)] }
        if affectedFinishes { items.append(("Floor & wall repairs",1500,4500)) }
        if affectedBelongings { items.append(("Belongings",600,2000)) }
        return items
    }
    private var report: String {
        "RESILIENT ROOTS / ROOM RECOVERY ASSESSMENT\n\nBased on user-confirmed visible conditions:\n" + observations.joined(separator:"\n") + "\n\nRecovery priorities:\n" + steps.enumerated().map { "\($0.offset + 1). \($0.element.0)\n\($0.element.1)" }.joined(separator:"\n\n") + "\n\nEntered room size: \(Int(roomArea)) square feet.\nPlanning allowance: \(money(allowances.reduce(0) { $0 + $1.1 }))–\(money(allowances.reduce(0) { $0 + $1.2 })).\nCalculated from the selected categories, entered room size and the app's stated planning allowances. Measurements, repair scope and prices require confirmation with qualified professionals.\n"
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            conditions
            Button { withAnimation(.easeInOut(duration: 0.25)) { showPlan = true } } label: {
                Label(showPlan ? "Update recovery plan" : "Build recovery plan", systemImage: "checklist")
                    .font(AppType.label(15)).frame(maxWidth: .infinity, minHeight: 52).foregroundStyle(AppPalette.paper)
                    .background(hasObservations ? AppPalette.accent : AppPalette.ink.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
            }.buttonStyle(.plain).disabled(!hasObservations)
            if showPlan && hasObservations {
                recoverySteps
                budget
                ShareLink(item: report) { Label("Share recovery report", systemImage: "square.and.arrow.up").font(AppType.label(14)).frame(minHeight:44) }.tint(AppPalette.accent)
            }
            VStack(alignment:.leading,spacing:8) {
                Text("Recovery guidance").font(AppType.label(13))
                Link("NFIP: document flood damage",destination:URL(string:"https://www.floodsmart.gov/recover/document-damage")!)
                Link("CDC: returning to a flooded home",destination:URL(string:"https://www.cdc.gov/floods/safety/reentering-your-flooded-home-safety.html")!)
            }.font(AppType.body(12))
        }.foregroundStyle(AppPalette.ink)
    }
    private var conditions: some View {
        VStack(alignment:.leading,spacing:15) {
            Label("PHOTO + YOUR OBSERVATIONS",systemImage:"doc.text.image").font(AppType.label(10)).tracking(0.7).foregroundStyle(AppPalette.accent)
            Text("What can you see?").font(AppType.heading(27))
            Text("Confirm the visible conditions. Your selections determine the recovery priorities and budget categories.").font(AppType.body(13))
            Toggle("Standing water in the room",isOn:$standingWater)
            Toggle("Flooring, walls or trim affected",isOn:$affectedFinishes)
            Toggle("Furniture or belongings affected",isOn:$affectedBelongings)
            if standingWater {
                VStack(alignment:.leading,spacing:6) {
                    Label("Keep access restricted",systemImage:"exclamationmark.triangle").font(AppType.label(15))
                    Text("Standing water can conceal electrical and other hazards. Arrange a qualified safety inspection before entering affected areas.").font(AppType.body(13))
                }.padding(14).background(AppPalette.sand.opacity(0.24),in:RoundedRectangle(cornerRadius:10))
            }
            Text("Water depth, hidden damage and electrical condition require an on-site inspection.").font(AppType.body(11))
        }.tint(AppPalette.accent).font(AppType.label(13)).padding(18).background(AppPalette.surface,in:RoundedRectangle(cornerRadius:15))
    }
    private var recoverySteps: some View {
        VStack(alignment:.leading,spacing:17) {
            Text(standingWater ? "Start with safety" : "Your recovery priorities").font(AppType.heading(24))
            ForEach(Array(steps.enumerated()),id:\.offset) { index,step in
                HStack(alignment:.top,spacing:12) {
                    Text(String(format:"%02d",index+1)).font(AppType.heading(22)).foregroundStyle(AppPalette.accent)
                    VStack(alignment:.leading,spacing:6) { Text(step.0).font(AppType.label(15));Text(step.1).font(AppType.body(13)) }
                }
            }
        }.padding(18).background(AppPalette.accentSurface,in:RoundedRectangle(cornerRadius:15))
    }
    private var budget: some View {
        VStack(alignment:.leading,spacing:14) {
            Text("Recovery budget").font(AppType.heading(24))
            Label("PLANNING ALLOWANCES",systemImage:"slider.horizontal.3").font(AppType.label(10)).foregroundStyle(AppPalette.accent)
            Text("\(money(allowances.reduce(0) { $0 + $1.1 })) – \(money(allowances.reduce(0) { $0 + $1.2 }))").font(AppType.heading(28)).contentTransition(.numericText())
            Text("Enter the affected room's area. The budget includes only the categories you selected above.").font(AppType.body(13))
            HStack { Text("Affected room size");Spacer();Text("\(Int(roomArea)) ft²").monospacedDigit() }.font(AppType.label(13))
            Slider(value:$roomArea,in:150...500,step:25).tint(AppPalette.accent).accessibilityLabel("Affected room size")
            ForEach(allowances,id:\.0) { item in
                VStack(alignment:.leading,spacing:7) {
                    HStack { Text(item.0);Spacer();Text("\(money(item.1))–\(money(item.2))").monospacedDigit() }.font(AppType.body(12))
                    GeometryReader { proxy in
                        ZStack(alignment:.leading) { Rectangle().fill(AppPalette.accentSurface);Rectangle().fill(AppPalette.accent).frame(width:proxy.size.width * CGFloat(item.2) / 4500) }
                    }.frame(height:7)
                }
            }
            DisclosureGroup("Budget assumptions") {
                VStack(alignment:.leading,spacing:8) {
                    Text("Starting allowances per 250 ft²: cleanup $800–$1,800; drying $500–$1,400; floor and wall repairs $1,500–$4,500; belongings $600–$2,000. Each scales with the entered area.")
                    Text("These are planning assumptions, not measured photo estimates or local contractor quotes. Confirm room measurements, repair scope and costs before making financial decisions.")
                }.font(AppType.body(11)).padding(.top,8)
            }.font(AppType.label(12))
        }.padding(18).background(AppPalette.surface,in:RoundedRectangle(cornerRadius:15))
    }
    private func money(_ amount:Int)->String { (Double(amount)*roomArea/250).formatted(.currency(code:"USD").precision(.fractionLength(0))) }
}
