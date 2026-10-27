import SwiftUI
import UIKit
import SceneKit

struct FinancialAssistanceView: View {
    @StateObject private var financialService = FinancialAssistanceService.shared
    @StateObject private var taskManager = TaskManager.shared
    @StateObject private var locationService = LocationService.shared
    @State private var selectedTab = 0
    @State private var showingFloodAlert = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Flood Risk Banner
                if showingFloodAlert {
                    floodRiskBanner
                }
                
                // Main Content
                TabView(selection: $selectedTab) {
                    DamageEstimatorPanel(userZip: locationService.userZip, floodSeverity: locationService.currentFloodSeverity)
                        .tag(0)
                    
                    AidReliefFinderPanel(userZip: locationService.userZip)
                        .tag(1)
                    
                    IncomeJobRecoveryPanel(userZip: locationService.userZip)
                        .tag(2)
                    
                    RiskPreventionPanel(userZip: locationService.userZip)
                        .tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            }
            .navigationTitle("Financial Assistance")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                checkFloodRisk()
            }
        }
    }
    
    private var floodRiskBanner: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(AppPalette.ink)
            Text("High flood risk detected in your area")
                .font(.system(.headline, design: .default))
                .foregroundColor(AppPalette.ink)
            Spacer()
            Button("Dismiss") {
                showingFloodAlert = false
            }
            .foregroundColor(AppPalette.ink)
        }
        .padding()
        .background(AppPalette.paper)
    }
    
    private func checkFloodRisk() {
        // Simulate flood risk check
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            showingFloodAlert = locationService.currentFloodSeverity != .minor
        }
    }
}

// MARK: - 3D Financial Impact Visualizer
struct FinancialImpact3DView: View {
    let estimate: DamageEstimate?
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: String = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text("3D Financial Impact Visualizer")
                        .font(.system(.largeTitle, design: .default))
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.system(.subheadline, design: .default))
                        .foregroundColor(AppPalette.ink)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.system(.headline, design: .default))
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.system(.caption, design: .monospaced))
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.system(.caption2, design: .monospaced))
                                                .foregroundColor(AppPalette.ink)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? AppPalette.accent : AppPalette.ink)
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding()
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 60))
                            .foregroundColor(AppPalette.ink)
                        
                        Text("Generate a damage estimate first")
                            .font(.system(.headline, design: .default))
                            .foregroundColor(AppPalette.ink)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.system(.subheadline, design: .default))
                            .foregroundColor(AppPalette.ink)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .navigationTitle("Financial Impact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct FinancialImpact3DSceneView: UIViewRepresentable {
    let estimate: DamageEstimate
    @Binding var selectedCategory: String
    
    func makeUIView(context: Context) -> SCNView {
        let sceneView = SCNView()
        sceneView.scene = createFinancialScene()
        sceneView.allowsCameraControl = true
        sceneView.autoenablesDefaultLighting = true
        sceneView.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.1)
        
        let camera = SCNCamera()
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 5, 10)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        sceneView.pointOfView = cameraNode
        
        return sceneView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {
        updateScene(uiView.scene)
    }
    
    private func createFinancialScene() -> SCNScene {
        let scene = SCNScene()
        
        let groundGeometry = SCNPlane(width: 20, height: 20)
        groundGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.2, green: 0.4, blue: 0.2, alpha: 1.0)
        let ground = SCNNode(geometry: groundGeometry)
        ground.rotation = SCNVector4(1, 0, 0, -Float.pi/2)
        scene.rootNode.addChildNode(ground)
        
        addFinancialBars(to: scene)
        addLighting(to: scene)
        
        return scene
    }
    
    private func addFinancialBars(to scene: SCNScene) {
        let categories = Array(estimate.categories.keys.sorted())
        let maxCost = estimate.categories.values.map { $0[1] }.max() ?? 1000
        
        for (index, category) in categories.enumerated() {
            let costs = estimate.categories[category] ?? [0, 0]
            let height = Float(costs[1] / maxCost * 5)
            
            let barGeometry = SCNBox(width: 1.5, height: CGFloat(height), length: 1.5, chamferRadius: 0.1)
            barGeometry.firstMaterial?.diffuse.contents = getCategoryColor(category)
            let bar = SCNNode(geometry: barGeometry)
            bar.position = SCNVector3(Float(index - categories.count/2) * 2.5, height/2, 0)
            bar.name = category
            scene.rootNode.addChildNode(bar)
        }
    }
    
    private func addLighting(to scene: SCNScene) {
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.color = UIColor.white
        ambientLight.intensity = 300
        let ambientNode = SCNNode()
        ambientNode.light = ambientLight
        scene.rootNode.addChildNode(ambientNode)
        
        let directionalLight = SCNLight()
        directionalLight.type = .directional
        directionalLight.color = UIColor.white
        directionalLight.intensity = 1000
        directionalLight.castsShadow = true
        let directionalNode = SCNNode()
        directionalNode.light = directionalLight
        directionalNode.position = SCNVector3(5, 10, 5)
        directionalNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(directionalNode)
    }
    
    private func updateScene(_ scene: SCNScene?) {
        guard let scene = scene else { return }
        
        for node in scene.rootNode.childNodes {
            if let name = node.name, name == selectedCategory {
                let highlightAction = SCNAction.sequence([
                    SCNAction.scale(to: 1.2, duration: 0.3),
                    SCNAction.scale(to: 1.0, duration: 0.3)
                ])
                node.runAction(highlightAction)
            }
        }
    }
    
    private func getCategoryColor(_ category: String) -> UIColor {
        switch category {
        case "walls": return .brown
        case "flooring": return .systemBrown
        case "electrical": return .yellow
        case "plumbing": return .blue
        case "appliances": return .gray
        case "furniture": return .purple
        case "basement": return .darkGray
        case "roof": return .red
        case "landscaping": return .green
        case "mold_remediation": return .systemGreen
        default: return .orange
        }
    }
}

// MARK: - Damage Estimator Panel
struct DamageEstimatorPanel: View {
    let userZip: String
    let floodSeverity: FloodSeverity
    @StateObject private var financialService = FinancialAssistanceService.shared
    @StateObject private var taskManager = TaskManager.shared
    @State private var propertyType: PropertyType = .singleFamily
    @State private var selectedCategories: Set<String> = []
    @State private var squareFootage: String = ""
    @State private var currentEstimate: DamageEstimate?
    @State private var gptSummary: String = ""
    @State private var isLoading = false
    @State private var showing3DVisualizer = false
    
    private let availableCategories = [
        "walls", "flooring", "electrical", "plumbing", "appliances",
        "furniture", "basement", "roof", "landscaping", "mold_remediation"
    ]
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Property Information
                propertyInfoSection
                
                // Damage Categories
                damageCategoriesSection
                
                // 3D Financial Impact Visualizer
                financialImpactVisualizer
                
                // Generate Estimate Button
                generateEstimateButton
                
                // Results
                if let estimate = currentEstimate {
                    estimateResultsSection(estimate)
                }
            }
            .padding()
        }
        .sheet(isPresented: $showing3DVisualizer) {
            FinancialImpact3DView(estimate: currentEstimate)
        }
    }
    
    private var propertyInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Property Information")
                .font(.system(.headline, design: .default))
            
            Picker("Property Type", selection: $propertyType) {
                ForEach(PropertyType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(MenuPickerStyle())
            
            HStack {
                Text("Square Footage (optional):")
                TextField("e.g., 2000", text: $squareFootage)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.numberPad)
            }
        }
        .padding()
        .background(AppPalette.paper)
        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
    }
    
    private var damageCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Affected Areas")
                .font(.system(.headline, design: .default))
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                ForEach(availableCategories, id: \.self) { category in
                    Button(action: {
                        if selectedCategories.contains(category) {
                            selectedCategories.remove(category)
                        } else {
                            selectedCategories.insert(category)
                        }
                    }) {
                        HStack {
                            Image(systemName: selectedCategories.contains(category) ? "checkmark.square.fill" : "square")
                                .foregroundColor(selectedCategories.contains(category) ? .blue : .gray)
                            Text(category.capitalized)
                                .font(.system(.subheadline, design: .default))
                            Spacer()
                        }
                        .padding()
                        .background(selectedCategories.contains(category) ? AppPalette.paper : Color.clear)
                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                        .overlay(
                            RoundedRectangle(cornerRadius: 2)
                                .stroke(selectedCategories.contains(category) ? AppPalette.accent : AppPalette.ink, lineWidth: 1)
                        )
                    }
                    .foregroundColor(AppPalette.ink)
                }
            }
        }
        .padding()
        .background(AppPalette.paper)
        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
    }
    
    private var financialImpactVisualizer: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("3D Financial Impact Visualizer")
                .font(.system(.headline, design: .default))
            
            Button(action: {
                showing3DVisualizer = true
            }) {
                HStack {
                    Image(systemName: "cube.box.fill")
                    Text("View 3D Damage Assessment")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    AppPalette.accent
                )
                .foregroundColor(AppPalette.paper)
                .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
            }
            
            Text("Interactive 3D visualization of flood damage costs and recovery timeline")
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(AppPalette.ink)
        }
        .padding()
        .background(AppPalette.paper)
        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
    }
    
    private var generateEstimateButton: some View {
        Button(action: generateEstimate) {
            HStack {
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                } else {
                    Image(systemName: "calculator")
                }
                Text(isLoading ? "Generating..." : "Generate Damage Estimate")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(selectedCategories.isEmpty ? AppPalette.ink : AppPalette.accent)
            .foregroundColor(AppPalette.paper)
            .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
        }
        .disabled(selectedCategories.isEmpty || isLoading)
    }
    
    private func estimateResultsSection(_ estimate: DamageEstimate) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Damage Estimate Results")
                .font(.system(.headline, design: .default))
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Total Estimated Cost Range:")
                    .font(.system(.subheadline, design: .default))
                    .fontWeight(.medium)
                
                Text("$\(Int(estimate.totalRange[0])) - $\(Int(estimate.totalRange[1]))")
                    .font(.system(.title2, design: .default))
                    .fontWeight(.bold)
                    .foregroundColor(AppPalette.accent)
            }
            
            if !gptSummary.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("AI Analysis:")
                        .font(.system(.subheadline, design: .default))
                        .fontWeight(.medium)
                    
                    Text(gptSummary)
                        .font(.system(.body, design: .default))
                        .padding()
                        .background(AppPalette.paper)
                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                }
            }
            
            Button(action: {
                // Export functionality
                exportEstimate(estimate)
            }) {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text("Export Estimate")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppPalette.ink)
                .foregroundColor(AppPalette.paper)
                .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
            }
        }
        .padding()
        .background(AppPalette.paper)
        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
    }
    
    private func generateEstimate() {
        isLoading = true
        
        let categories = selectedCategories.reduce(into: [String: [Double]]()) { result, category in
            let baseCost = getBaseCost(for: category)
            let multiplier = propertyType.baseMultiplier
            let minCost = baseCost * multiplier * 0.8
            let maxCost = baseCost * multiplier * 1.2
            result[category] = [minCost, maxCost]
        }
        
        let estimate = DamageEstimate(
            userId: "user123",
            zip: userZip,
            propertyType: propertyType,
            severity: floodSeverity,
            categories: categories
        )
        
        currentEstimate = estimate
        
        // Generate AI summary
        let service = OpenAIService()
        service.getChatCompletion(prompt: """
        Analyze this flood damage estimate and provide a brief summary:
        
        Property Type: \(propertyType.rawValue)
        Affected Areas: \(selectedCategories.joined(separator: ", "))
        Total Cost Range: $\(Int(estimate.totalRange[0])) - $\(Int(estimate.totalRange[1]))
        
        Provide 2-3 sentences about the damage assessment and next steps.
        """) { response in
            DispatchQueue.main.async {
                self.gptSummary = response ?? "Analysis unavailable"
                self.isLoading = false
            }
        }
    }
    
    private func getBaseCost(for category: String) -> Double {
        switch category {
        case "walls": return 5000
        case "flooring": return 3000
        case "electrical": return 2000
        case "plumbing": return 1500
        case "appliances": return 4000
        case "furniture": return 2000
        case "basement": return 8000
        case "roof": return 6000
        case "landscaping": return 1000
        case "mold_remediation": return 3000
        default: return 1000
        }
    }
    
    private func exportEstimate(_ estimate: DamageEstimate) {
        // Export functionality would go here
        print("Exporting estimate: \(estimate)")
    }
}

// MARK: - Aid Relief Finder Panel
struct AidReliefFinderPanel: View {
    let userZip: String
    
    @StateObject private var financialService = FinancialAssistanceService.shared
    @StateObject private var taskManager = TaskManager.shared
    @State private var showingNewRequest = false
    @State private var selectedProgram: AidProgram?
    @State private var showingApplication = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Find Financial Aid Programs")
                    .font(.system(.title2, design: .default))
                    .fontWeight(.bold)
                
                ForEach(financialService.aidPrograms, id: \.id) { program in
                    AidProgramCard(program: program) {
                        selectedProgram = program
                        showingApplication = true
                    }
                }
                
                Button(action: {
                    showingNewRequest = true
                }) {
                    HStack {
                        Image(systemName: "plus")
                        Text("Request New Aid Program")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppPalette.accent)
                    .foregroundColor(AppPalette.paper)
                    .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                }
            }
            .padding()
        }
        .sheet(isPresented: $showingNewRequest) {
            NewAidRequestView(userZip: userZip)
        }
        .sheet(isPresented: $showingApplication) {
            if let program = selectedProgram {
                AidApplicationView(program: program)
            }
        }
    }
}

// MARK: - Income Job Recovery Panel
struct IncomeJobRecoveryPanel: View {
    let userZip: String
    
    @StateObject private var financialService = FinancialAssistanceService.shared
    @State private var showingNewJob = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Job Recovery & Income Support")
                    .font(.system(.title2, design: .default))
                    .fontWeight(.bold)
                
                ForEach(financialService.jobPosts, id: \.id) { job in
                    JobPostCard(job: job)
                }
                
                Button(action: {
                    showingNewJob = true
                }) {
                    HStack {
                        Image(systemName: "plus")
                        Text("Post New Job")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(AppPalette.ink)
                    .foregroundColor(AppPalette.paper)
                    .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                }
            }
            .padding()
        }
        .sheet(isPresented: $showingNewJob) {
            NewJobPostView(userZip: userZip)
        }
    }
}

// MARK: - Risk Prevention Panel
struct RiskPreventionPanel: View {
    let userZip: String
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Risk Prevention & Preparedness")
                    .font(.system(.title2, design: .default))
                    .fontWeight(.bold)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Flood Insurance")
                        .font(.system(.headline, design: .default))
                    
                    Text("Check your flood insurance coverage and consider additional protection.")
                        .font(.system(.body, design: .default))
                        .foregroundColor(AppPalette.ink)
                }
                .padding()
                .background(AppPalette.paper)
                .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Emergency Fund")
                        .font(.system(.headline, design: .default))
                    
                    Text("Build an emergency fund to cover unexpected flood-related expenses.")
                        .font(.system(.body, design: .default))
                        .foregroundColor(AppPalette.ink)
                }
                .padding()
                .background(AppPalette.paper)
                .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Home Improvements")
                        .font(.system(.headline, design: .default))
                    
                    Text("Consider flood-resistant improvements to reduce future damage risk.")
                        .font(.system(.body, design: .default))
                        .foregroundColor(AppPalette.ink)
                }
                .padding()
                .background(AppPalette.paper)
                .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
            }
            .padding()
        }
    }
}

// MARK: - Supporting Views
struct AidProgramCard: View {
    let program: AidProgram
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                Text(program.name)
                    .font(.system(.headline, design: .default))
                    .foregroundColor(AppPalette.ink)
                
                Text(program.eligibility)
                    .font(.system(.subheadline, design: .default))
                    .foregroundColor(AppPalette.ink)
                    .lineLimit(2)
                
                HStack {
                    if let maxAmount = program.maxAmount {
                        Text("Max Amount: $\(Int(maxAmount))")
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(AppPalette.accent)
                    }
                    Spacer()
                    Text(program.type.rawValue)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                }
            }
            .padding()
            .background(AppPalette.paper)
            .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
            
        }
    }
}

struct JobPostCard: View {
    let job: JobPost
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(job.title)
                .font(.system(.headline, design: .default))
            
            Text(job.description)
                .font(.system(.subheadline, design: .default))
                .foregroundColor(AppPalette.ink)
                .lineLimit(2)
            
            HStack {
                Text(job.locationZip)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.accent)
                Spacer()
                Text(job.compensation)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(AppPalette.ink)
            }
        }
        .padding()
        .background(AppPalette.paper)
        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
        
    }
}

// MARK: - Sheet Views
struct NewAidRequestView: View {
    let userZip: String
    @Environment(\.dismiss) private var dismiss
    @State private var requestTitle = ""
    @State private var requestDescription = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Request Details") {
                    TextField("Title", text: $requestTitle)
                    TextField("Description", text: $requestDescription, axis: .vertical)
                }
            }
            .navigationTitle("New Aid Request")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Submit") {
                        submitRequest()
                    }
                }
            }
        }
    }
    
    private func submitRequest() {
        // Submit request logic
        dismiss()
    }
}

struct AidApplicationView: View {
    let program: AidProgram
    @Environment(\.dismiss) private var dismiss
    @State private var applicationText = ""
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            VStack {
                if isLoading {
                    ProgressView("Generating application...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        Text(applicationText)
                            .padding()
                    }
                }
            }
            .navigationTitle("Application")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Submit") {
                        submitApplication()
                    }
                }
            }
            .onAppear {
                generateApplication()
            }
        }
    }
    
    private func generateApplication() {
        isLoading = true
        
        let service = OpenAIService()
        service.getChatCompletion(prompt: """
        Generate a FEMA aid application for: \(program.name)
        Eligibility: \(program.eligibility)
        Max Amount: $\(program.maxAmount ?? 0)
        
        Create a professional application that highlights flood damage and need for assistance.
        """) { response in
            DispatchQueue.main.async {
                self.applicationText = response ?? "Unable to generate application at this time."
                self.isLoading = false
            }
        }
    }
    
    private func submitApplication() {
        // Submit application logic
        dismiss()
    }
}

struct NewJobPostView: View {
    let userZip: String
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var description = ""
    @State private var category = "general"
    @State private var compensation = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Job Details") {
                    TextField("Job Title", text: $title)
                    TextField("Description", text: $description, axis: .vertical)
                    TextField("Compensation", text: $compensation)
                }
            }
            .navigationTitle("Post Job")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Post") {
                        postJob()
                    }
                }
            }
        }
    }
    
    private func postJob() {
        // Post job logic
        dismiss()
    }
}
