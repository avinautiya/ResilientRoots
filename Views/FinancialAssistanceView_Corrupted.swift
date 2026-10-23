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
                
                // Custom Tab Bar
                customTabBar
            }
            .navigationTitle("Financial Assistance")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        // Open chatbot with financial context
                        openFinancialChatbot()
                    }) {
                        Image(systemName: "message.circle")
                    }
                }
            }
            .onAppear {
                checkFloodRisk()
            }
        }
    }
    
    private var floodRiskBanner: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.red)
                Text("Flood Risk Detected")
                    .font(.headline)
                    .foregroundColor(.red)
                Spacer()
                Button("Dismiss") {
                    showingFloodAlert = false
                }
                .font(.caption)
            }
            
            Text("Flood risk detected in your area — review your financial recovery plan.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
        .padding(.horizontal)
    }
    
    private var customTabBar: some View {
        HStack(spacing: 12) {
            ForEach(0..<4) { index in
                Button(action: {
                    selectedTab = index
                }) {
                    VStack(spacing: 8) {
                        Image(systemName: tabIcon(for: index))
                            .font(.system(size: 24, weight: .medium))
                        Text(tabTitle(for: index))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(selectedTab == index ? .white : .primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 70)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(selectedTab == index ? Color.blue : Color(.systemGray6))
                            .shadow(color: selectedTab == index ? Color.blue.opacity(0.3) : Color.clear, radius: 4, x: 0, y: 2)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(selectedTab == index ? Color.blue : Color.clear, lineWidth: 2)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(Color(.separator)),
            alignment: .top
        )
    }
    
    private func tabIcon(for index: Int) -> String {
        switch index {
        case 0: return "dollarsign.circle"
        case 1: return "hand.raised"
        case 2: return "briefcase"
        case 3: return "shield"
        default: return "circle"
        }
    }
    
    private func tabTitle(for index: Int) -> String {
        switch index {
        case 0: return "Estimator"
        case 1: return "Aid Finder"
        case 2: return "Job Recovery"
        case 3: return "Prevention"
        default: return ""
        }
    }
    
    private func checkFloodRisk() {
        // Check flood risk based on location service data
        showingFloodAlert = locationService.hasFloodRisk
    }
    
    private func openFinancialChatbot() {
        // This would open the chatbot with financial assistance context
        // For now, we'll just show an alert
        print("Opening financial assistance chatbot")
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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
                
                // Photo Upload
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
    }
    
    private var propertyInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Property Information")
                .font(.headline)
            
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
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var damageCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Affected Areas")
                .font(.headline)
            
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
                            Image(systemName: selectedCategories.contains(category) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selectedCategories.contains(category) ? .blue : .gray)
                            Text(category.capitalized)
                                .font(.caption)
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(selectedCategories.contains(category) ? Color.blue.opacity(0.1) : Color(.systemGray5))
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var financialImpactVisualizer: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("3D Financial Impact Visualizer")
                .font(.headline)
            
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
                    LinearGradient(
                        colors: [Color.orange, Color.red],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            Text("Interactive 3D visualization of flood damage costs and recovery timeline")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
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
                Text(isLoading ? "Generating..." : "Generate Cost Estimate")
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(selectedCategories.isEmpty ? Color.gray : Color.blue)
            .foregroundColor(.white)
            .cornerRadius(8)
        }
        .disabled(selectedCategories.isEmpty || isLoading)
    }
    
    private func estimateResultsSection(_ estimate: DamageEstimate) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Cost Estimate")
                .font(.headline)
            
            // Total Cost Range
            VStack(alignment: .leading, spacing: 8) {
                Text("Total Estimated Cost:")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                HStack {
                    Text("$\(Int(estimate.totalRange[0]))")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    
                    Text("-")
                        .font(.title2)
                    
                    Text("$\(Int(estimate.totalRange[1]))")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.red)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(8)
            
            // Category Breakdown
            if !estimate.categories.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Category Breakdown:")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                        if let costs = estimate.categories[category] {
                            HStack {
                                Text(category.capitalized)
                                Spacer()
                                Text("$\(Int(costs[0])) - $\(Int(costs[1]))")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
            
            // GPT Summary
            if !gptSummary.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Recovery Summary:")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    Text(gptSummary)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
            
            // Action Buttons
            HStack {
                Button("Add Tasks to Checklist") {
                    addTasksToChecklist(estimate)
                }
                .buttonStyle(.borderedProminent)
                
                Spacer()
                
                Button("Export Bundle") {
                    exportRecoveryBundle(estimate)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private func generateEstimate() {
        guard !selectedCategories.isEmpty else { return }
        
        isLoading = true
        
        let estimate = financialService.createDamageEstimate(
            userId: "user123", // Replace with actual user ID
            zip: userZip,
            propertyType: propertyType,
            severity: floodSeverity,
            categories: Array(selectedCategories),
            squareFootage: Double(squareFootage),
            photoTags: photoTags
        )
        
        currentEstimate = estimate
        
        // Generate GPT summary
        financialService.generateDamageSummary(for: estimate) { summary in
            DispatchQueue.main.async {
                self.gptSummary = summary ?? "Unable to generate summary at this time."
                self.isLoading = false
            }
        }
    }
    
    private func addTasksToChecklist(_ estimate: DamageEstimate) {
        let tasks = [
            "Document damage with photos",
            "Contact insurance provider",
            "Apply for FEMA assistance",
            "Get contractor estimates",
            "Save $\(Int(estimate.totalRange[0] / 12)) monthly for recovery fund"
        ]
        
        for task in tasks {
            taskManager.addTask(task, priority: .medium)
        }
    }
    
    private func exportRecoveryBundle(_ estimate: DamageEstimate) {
        guard let pdfData = ExportService.shared.exportRecoveryBundle(estimate: estimate, gptSummary: gptSummary) else {
            print("Failed to generate PDF")
            return
        }
        
        let filename = "FloodRecoveryBundle_\(estimate.id.uuidString.prefix(8)).pdf"
        if let fileURL = ExportService.shared.savePDFToDocuments(data: pdfData, filename: filename) {
            print("PDF saved to: \(fileURL)")
            // Here you could show a success alert or share the file
        } else {
            print("Failed to save PDF")
        }
    }
    .sheet(isPresented: $showing3DVisualizer) {
        FinancialImpact3DView(estimate: currentEstimate)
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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
                // Available Aid Programs
                aidProgramsSection
                
                // Community Matching Board
                communityMatchingSection
            }
            .padding()
        }
    }
    
    private var aidProgramsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Available Aid Programs")
                .font(.headline)
            
            ForEach(financialService.getAidPrograms(for: userZip)) { program in
                AidProgramCard(program: program) {
                    selectedProgram = program
                    showingApplication = true
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var communityMatchingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Community Matching Board")
                    .font(.headline)
                Spacer()
                Button("Post Request") {
                    showingNewRequest = true
                }
                .buttonStyle(.borderedProminent)
            }
            
            ForEach(financialService.getAidRequests(for: userZip)) { request in
                AidRequestCard(request: request)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

// MARK: - Income Job Recovery Panel
struct IncomeJobRecoveryPanel: View {
    let userZip: String
    
    @StateObject private var financialService = FinancialAssistanceService.shared
    @StateObject private var taskManager = TaskManager.shared
    @State private var showingNewJob = false
    @State private var selectedCategory: JobCategory = .cleanup
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Job Categories
                jobCategoriesSection
                
                // Available Jobs
                availableJobsSection
                
                // Post New Job
                postJobSection
            }
            .padding()
        }
    }
    
    private var jobCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Job Categories")
                .font(.headline)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                ForEach(JobCategory.allCases, id: \.self) { category in
                    Button(action: {
                        selectedCategory = category
                    }) {
                        VStack {
                            Image(systemName: categoryIcon(for: category))
                                .font(.title2)
                            Text(category.rawValue)
                                .font(.caption)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selectedCategory == category ? Color.blue.opacity(0.1) : Color(.systemGray5))
                        .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var availableJobsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Available Jobs")
                .font(.headline)
            
            ForEach(financialService.getJobPosts(for: userZip)) { job in
                JobPostCard(job: job)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var postJobSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Post a Job")
                .font(.headline)
            
            Button("Create New Job Post") {
                showingNewJob = true
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(8)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .sheet(isPresented: $showingNewJob) {
            NewJobPostView(userZip: userZip)
        }
    }
    
    private func categoryIcon(for category: JobCategory) -> String {
        switch category {
        case .cleanup: return "sparkles"
        case .repair: return "wrench"
        case .transport: return "car"
        case .childcare: return "person.2"
        case .cooking: return "fork.knife"
        case .other: return "ellipsis"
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

// MARK: - Risk Prevention Panel
struct RiskPreventionPanel: View {
    let userZip: String
    
    @StateObject private var financialService = FinancialAssistanceService.shared
    @StateObject private var taskManager = TaskManager.shared
    @State private var monthlySavings: String = ""
    @State private var targetAmount: String = ""
    @State private var currentKit: EmergencyKit?
    @State private var riskProfile: RiskProfile?
    @State private var savingsAdvice: String = ""
    @State private var riskExplanation: String = ""
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Savings Simulator
                savingsSimulatorSection
                
                // Emergency Kit Builder
                emergencyKitSection
                
                // Risk Assessment
                riskAssessmentSection
                
                // Resilience Score
                resilienceScoreSection
            }
            .padding()
        }
        .onAppear {
            setupData()
        }
    }
    
    private var savingsSimulatorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Savings Simulator")
                .font(.headline)
            
            HStack {
                Text("Monthly Savings:")
                TextField("$500", text: $monthlySavings)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.numberPad)
            }
            
            HStack {
                Text("Target Amount:")
                TextField("$10,000", text: $targetAmount)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.numberPad)
            }
            
            Button("Calculate Timeline") {
                calculateSavingsTimeline()
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(8)
            
            if !savingsAdvice.isEmpty {
                Text(savingsAdvice)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var emergencyKitSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Emergency Kit Builder")
                .font(.headline)
            
            if let kit = currentKit {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Total Cost: $\(Int(kit.totalCost))")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    ForEach(kit.items) { item in
                        HStack {
                            Button(action: {
                                financialService.updateKitItem(kitId: kit.id, itemId: item.id, isPurchased: !item.isPurchased)
                            }) {
                                Image(systemName: item.isPurchased ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(item.isPurchased ? .green : .gray)
                            }
                            
                            Text(item.name)
                            Spacer()
                            Text("$\(Int(item.cost))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            } else {
                Button("Create Emergency Kit") {
                    currentKit = financialService.createEmergencyKit(userId: "user123")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var riskAssessmentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Risk Assessment")
                .font(.headline)
            
            if let profile = riskProfile {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Risk Level:")
                        Spacer()
                        Text(profile.riskLevel.rawValue)
                            .fontWeight(.semibold)
                            .foregroundColor(Color(profile.riskLevel.color))
                    }
                    
                    HStack {
                        Text("Flood Frequency:")
                        Spacer()
                        Text("\(profile.floodFrequency) per decade")
                    }
                    
                    HStack {
                        Text("Insurance Premium:")
                        Spacer()
                        Text("$\(Int(profile.insurancePremium))/year")
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
            
            Button("Generate Risk Explanation") {
                generateRiskExplanation()
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(8)
            
            if !riskExplanation.isEmpty {
                Text(riskExplanation)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var resilienceScoreSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Resilience Score")
                .font(.headline)
            
            if let profile = riskProfile {
                VStack(spacing: 8) {
                    Text("\(profile.resilienceScore)/100")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(resilienceColor(score: profile.resilienceScore))
                    
                    Text(resilienceDescription(score: profile.resilienceScore))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private func setupData() {
        // Create default risk profile if none exists
        if riskProfile == nil {
            riskProfile = financialService.createRiskProfile(
                userId: "user123",
                zip: userZip,
                floodFrequency: 3,
                insurancePremium: 1200
            )
        }
        
        // Create emergency kit if none exists
        if currentKit == nil {
            currentKit = financialService.emergencyKits.first
        }
    }
    
    private func calculateSavingsTimeline() {
        guard let monthly = Double(monthlySavings),
              let target = Double(targetAmount),
              monthly > 0,
              target > 0 else { return }
        
        _ = financialService.createSavingsPlan(
            userId: "user123",
            monthlySavings: monthly,
            targetAmount: target
        )
        
        financialService.generateSavingsAdvice(monthlySavings: monthly, targetCost: target) { advice in
            DispatchQueue.main.async {
                self.savingsAdvice = advice ?? "Unable to generate advice at this time."
            }
        }
    }
    
    private func generateRiskExplanation() {
        guard let profile = riskProfile else { return }
        
        financialService.generateRiskExplanation(frequency: profile.floodFrequency) { explanation in
            DispatchQueue.main.async {
                self.riskExplanation = explanation ?? "Unable to generate risk explanation at this time."
            }
        }
    }
    
    private func resilienceColor(score: Int) -> Color {
        switch score {
        case 0..<25: return .red
        case 25..<50: return .orange
        case 50..<75: return .yellow
        default: return .green
        }
    }
    
    private func resilienceDescription(score: Int) -> String {
        switch score {
        case 0..<25: return "High vulnerability - immediate action needed"
        case 25..<50: return "Moderate vulnerability - improvement needed"
        case 50..<75: return "Good preparedness - continue building resilience"
        default: return "Excellent resilience - well prepared"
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

// MARK: - Supporting Views
struct AidProgramCard: View {
    let program: AidProgram
    let onApply: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(program.name)
                    .font(.headline)
                Spacer()
                Text(program.type.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(4)
            }
            
            Text(program.eligibility)
                .font(.caption)
                .foregroundColor(.secondary)
            
            if let maxAmount = program.maxAmount {
                Text("Max: $\(Int(maxAmount))")
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            
            Button("Apply") {
                onApply()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .shadow(radius: 2)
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

struct AidRequestCard: View {
    let request: AidRequest
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(request.role.rawValue)
                    .font(.headline)
                    .foregroundColor(request.role == .request ? .red : .green)
                Spacer()
                Text("$\(Int(request.amount))")
                    .font(.headline)
                    .fontWeight(.bold)
            }
            
            Text(request.description)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(request.createdAt.formatted(date: .abbreviated, time: .omitted))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .shadow(radius: 2)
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

struct JobPostCard: View {
    let job: JobPost
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(job.title)
                    .font(.headline)
                Spacer()
                Text(job.category.rawValue)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(4)
            }
            
            Text(job.description)
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack {
                Text(job.compensation)
                    .font(.caption)
                    .fontWeight(.semibold)
                Spacer()
                Text(job.createdAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .shadow(radius: 2)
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

// MARK: - Sheet Views
struct NewAidRequestView: View {
    let userZip: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var financialService = FinancialAssistanceService.shared
    @State private var description = ""
    @State private var amount = ""
    @State private var role: RequestRole = .request
    @State private var isAnonymous = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("Request Details") {
                    Picker("Type", selection: $role) {
                        ForEach(RequestRole.allCases, id: \.self) { role in
                            Text(role.rawValue).tag(role)
                        }
                    }
                    
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                    
                    TextField("Amount", text: $amount)
                        .keyboardType(.numberPad)
                }
                
                Section {
                    Toggle("Post Anonymously", isOn: $isAnonymous)
                }
            }
            .navigationTitle("New Request")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Post") {
                        postRequest()
                    }
                    .disabled(description.isEmpty || amount.isEmpty)
                }
            }
        }
    }
    
    private func postRequest() {
        guard let amountValue = Double(amount) else { return }
        
        financialService.createAidRequest(
            userId: "user123",
            description: description,
            amount: amountValue,
            role: role,
            locationZip: userZip,
            isAnonymous: isAnonymous
        )
        
        dismiss()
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

struct AidApplicationView: View {
    let program: AidProgram
    @Environment(\.dismiss) private var dismiss
    @StateObject private var financialService = FinancialAssistanceService.shared
    @State private var applicationText = ""
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text(program.name)
                    .font(.headline)
                
                Text("Required Documents:")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                ForEach(program.requiredDocuments, id: \.self) { document in
                    HStack {
                        Image(systemName: "doc.text")
                        Text(document)
                        Spacer()
                    }
                }
                
                TextEditor(text: $applicationText)
                    .frame(minHeight: 200)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                
                Button("Generate Application") {
                    generateApplication()
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
                .disabled(isLoading)
                
                Spacer()
            }
            .padding()
            .navigationTitle("Application")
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
    
    private func generateApplication() {
        isLoading = true
        
        // Use a sample estimate for now
        let sampleEstimate = DamageEstimate(
            userId: "user123",
            zip: "750xx",
            propertyType: .singleFamily,
            severity: .moderate,
            categories: ["walls": [3000, 5000]],
            photoTags: ["water damage"]
        )
        
        financialService.generateAidApplication(for: program, estimate: sampleEstimate) { text in
            DispatchQueue.main.async {
                self.applicationText = text ?? "Unable to generate application at this time."
                self.isLoading = false
            }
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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

struct NewJobPostView: View {
    let userZip: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var financialService = FinancialAssistanceService.shared
    @State private var title = ""
    @State private var description = ""
    @State private var category: JobCategory = .cleanup
    @State private var compensation = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Job Details") {
                    TextField("Job Title", text: $title)
                    
                    Picker("Category", selection: $category) {
                        ForEach(JobCategory.allCases, id: \.self) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                    
                    TextField("Compensation", text: $compensation)
                }
            }
            .navigationTitle("New Job Post")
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
                    .disabled(title.isEmpty || description.isEmpty || compensation.isEmpty)
                }
            }
        }
    }
    
    private func postJob() {
        financialService.createJobPost(
            userId: "user123",
            title: title,
            description: description,
            category: category,
            locationZip: userZip,
            compensation: compensation
        )
        
        dismiss()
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
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive visualization of flood damage costs")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                if let estimate = estimate {
                    FinancialImpact3DSceneView(estimate: estimate, selectedCategory: $selectedCategory)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(12)
                        .padding()
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Damage Categories")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(estimate.categories.keys.sorted()), id: \.self) { category in
                                    Button(action: {
                                        selectedCategory = category
                                    }) {
                                        VStack(spacing: 4) {
                                            Text(category.capitalized)
                                                .font(.caption)
                                                .fontWeight(.medium)
                                            
                                            Text("$\(Int(estimate.categories[category]?[0] ?? 0)) - $\(Int(estimate.categories[category]?[1] ?? 0))")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(selectedCategory == category ? Color.blue : Color.gray.opacity(0.2))
                                        .foregroundColor(selectedCategory == category ? .white : .primary)
                                        .cornerRadius(8)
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
                            .foregroundColor(.gray)
                        
                        Text("Generate a damage estimate first")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("Create an estimate to see the 3D visualization")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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
