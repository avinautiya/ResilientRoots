//
//  ARFloodVisualizerView.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/13/25.
//

import SwiftUI
import SceneKit

struct ARFloodVisualizerView: View {
    @State private var floodHeight: Double = 2.0 // feet
    @State private var is3DActive = false
    @State private var showingHeightPicker = false
    @State private var errorMessage: String?
    @State private var selectedScenario: FloodScenario = .moderate
    @State private var showDamageAssessment = false
    @State private var animationSpeed: Double = 1.0
    @Environment(\.dismiss) private var dismiss
    
    enum FloodScenario: String, CaseIterable {
        case minor = "Minor Flood (1-3 ft)"
        case moderate = "Moderate Flood (3-6 ft)"
        case major = "Major Flood (6-12 ft)"
        case catastrophic = "Catastrophic (12+ ft)"
        
        var heightRange: ClosedRange<Double> {
            switch self {
            case .minor: return 1.0...3.0
            case .moderate: return 3.0...6.0
            case .major: return 6.0...12.0
            case .catastrophic: return 12.0...20.0
            }
        }
        
        var color: Color {
            switch self {
            case .minor: return .green
            case .moderate: return .yellow
            case .major: return .orange
            case .catastrophic: return .red
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Header
                VStack(spacing: 8) {
                    Text("Advanced Flood Visualizer")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Interactive 3D flood simulation with damage assessment")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top)
                
                // Scenario Selection
                VStack(spacing: 12) {
                    Text("Flood Scenario")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Picker("Scenario", selection: $selectedScenario) {
                        ForEach(FloodScenario.allCases, id: \.self) { scenario in
                            Text(scenario.rawValue)
                                .tag(scenario)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .onChange(of: selectedScenario) { _, newScenario in
                        floodHeight = newScenario.heightRange.lowerBound
                    }
                }
                .padding()
                .background(selectedScenario.color.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Advanced Height Controls
                VStack(spacing: 16) {
                    HStack {
                        Text("Flood Height: \(floodHeight, specifier: "%.1f") feet")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Spacer()
                        
                        Text(floodRiskLevel)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(floodRiskColor.opacity(0.2))
                            .foregroundColor(floodRiskColor)
                            .cornerRadius(8)
                    }
                    
                    Slider(value: $floodHeight, in: selectedScenario.heightRange, step: 0.5)
                        .accentColor(selectedScenario.color)
                        .padding(.horizontal)
                    
                    HStack(spacing: 15) {
                        ForEach([1.0, 3.0, 6.0, 10.0, 15.0], id: \.self) { height in
                            if selectedScenario.heightRange.contains(height) {
                                Button("\(Int(height)) ft") { 
                                    floodHeight = height 
                                }
                                .buttonStyle(.bordered)
                                .foregroundColor(selectedScenario.color)
                            }
                        }
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Advanced Controls
                HStack(spacing: 15) {
                    Button(action: {
                        is3DActive = true
                    }) {
                        HStack {
                            Image(systemName: "cube.fill")
                                .font(.title2)
                            Text("Launch 3D Simulation")
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selectedScenario.color)
                        .cornerRadius(12)
                    }
                    
                    Button(action: {
                        showDamageAssessment = true
                    }) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.title2)
                            Text("Damage Assessment")
                                .font(.headline)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
                
                // Info Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("How it works:")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "1.circle.fill")
                                .foregroundColor(.blue)
                            Text("Adjust the flood height using the slider")
                        }
                        
                        HStack {
                            Image(systemName: "2.circle.fill")
                                .foregroundColor(.blue)
                            Text("Tap 'Launch 3D Visualization' to see the water level")
                        }
                        
                        HStack {
                            Image(systemName: "3.circle.fill")
                                .foregroundColor(.blue)
                            Text("Use gestures to rotate and zoom the 3D scene")
                        }
                    }
                    .font(.subheadline)
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $is3DActive) {
            Flood3DVisualizationView(floodHeight: floodHeight)
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") {
                errorMessage = nil
            }
        } message: {
            if let error = errorMessage {
                Text(error)
            }
        }
        .sheet(isPresented: $showDamageAssessment) {
            DamageAssessmentView(floodHeight: floodHeight, scenario: selectedScenario)
        }
    }
    
    // MARK: - Computed Properties
    private var floodRiskLevel: String {
        switch floodHeight {
        case 0..<3: return "LOW"
        case 3..<6: return "MODERATE"
        case 6..<12: return "HIGH"
        default: return "EXTREME"
        }
    }
    
    private var floodRiskColor: Color {
        switch floodHeight {
        case 0..<3: return .green
        case 3..<6: return .yellow
        case 6..<12: return .orange
        default: return .red
        }
    }
}

// MARK: - 3D Visualization View
struct Flood3DVisualizationView: View {
    let floodHeight: Double
    @Environment(\.dismiss) private var dismiss
    @State private var showPeople = true
    @State private var showInfo = false
    @State private var currentTimeStep = 0.0
    // Build the scene once so SwiftUI re-renders don't recreate it
    @State private var scene: SCNScene? = nil

    var body: some View {
        NavigationView {
            ZStack {
                // 3D Scene — use the pre-built scene, show placeholder until ready
                if let s = scene {
                    SceneView(scene: s)
                        .ignoresSafeArea()
                } else {
                    Color.black.ignoresSafeArea()
                    ProgressView("Building 3D scene…")
                        .foregroundColor(.white)
                }
                
                // Overlay controls
                VStack {
                    HStack {
                        Button(action: {
                            showPeople.toggle()
                            // Toggle visibility on existing scene nodes — no rebuild needed
                            scene?.rootNode.childNodes
                                .filter { $0.name?.hasPrefix("person_") == true }
                                .forEach { $0.isHidden = !showPeople }
                        }) {
                            Image(systemName: showPeople ? "person.2.fill" : "person.2")
                                .font(.title)
                                .foregroundColor(.white)
                        }
                        .padding()
                        .background(Color.black.opacity(0.7))
                        .cornerRadius(8)
                        
                        Spacer()
                        
                        Button(action: {
                            showInfo.toggle()
                        }) {
                            Image(systemName: "info.circle.fill")
                                .font(.title)
                                .foregroundColor(.white)
                        }
                        .padding()
                        .background(Color.black.opacity(0.7))
                        .cornerRadius(8)
                        
                        Button("Close") {
                            dismiss()
                        }
                        .padding()
                        .background(Color.black.opacity(0.7))
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                    .padding()
                    
                    Spacer()
                    
                    // Educational information panel
                    VStack(spacing: 8) {
                        Text("Flood Impact Reference")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Text("Water Level: \(floodHeight, specifier: "%.1f") feet")
                            .font(.subheadline)
                            .foregroundColor(.white)
                        
                        Text(getFloodImpactDescription())
                            .font(.caption)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding()
                    .background(Color.black.opacity(0.7))
                    .cornerRadius(12)
                    .padding()
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            // SceneKit must be used on the main thread
            scene = createFloodScene()
        }
        .sheet(isPresented: $showInfo) {
            FloodInfoView(floodHeight: floodHeight)
        }
    }
    
    private func getFloodImpactDescription() -> String {
        switch floodHeight {
        case 0..<1:
            return "Ankle-deep water - minor inconvenience"
        case 1..<3:
            return "Knee to waist deep - dangerous for children"
        case 3..<6:
            return "Chest to head deep - life-threatening"
        case 6..<10:
            return "Overhead depth - immediate evacuation needed"
        default:
            return "Catastrophic flooding - extreme danger"
        }
    }
    
    private func createFloodScene() -> SCNScene {
        let scene = SCNScene()

        // Camera — added to the scene so SceneView can use it as pointOfView
        let cameraNode = SCNNode()
        cameraNode.name = "mainCamera"
        cameraNode.camera = SCNCamera()
        cameraNode.position = SCNVector3(0, 8, 12)
        cameraNode.eulerAngles = SCNVector3(-Float.pi / 8, 0, 0)
        scene.rootNode.addChildNode(cameraNode)

        // Background sky colour (avoids pure black if geometry doesn't fill screen)
        scene.background.contents = UIColor(red: 0.53, green: 0.81, blue: 0.98, alpha: 1.0)

        // Create detailed ground with texture
        let groundGeometry = SCNPlane(width: 20, height: 20)
        groundGeometry.firstMaterial?.diffuse.contents = createGroundTexture()
        groundGeometry.firstMaterial?.isDoubleSided = true
        let groundNode = SCNNode(geometry: groundGeometry)
        groundNode.rotation = SCNVector4(1, 0, 0, -Float.pi/2)
        groundNode.position = SCNVector3(0, 0, 0)
        scene.rootNode.addChildNode(groundNode)

        // Create realistic water with waves and debris
        let waterNode = createRealisticWater(floodHeight: floodHeight)
        scene.rootNode.addChildNode(waterNode)

        // Add detailed residential area
        addDetailedResidentialArea(to: scene, floodHeight: floodHeight)

        // Always add people; toggle button shows/hides them by name
        addPeopleForScale(to: scene, floodHeight: floodHeight)

        // Add interactive car evacuation simulation
        addCarEvacuationSimulation(to: scene, floodHeight: floodHeight)

        // Add floating debris and objects
        addFloatingDebris(to: scene, floodHeight: floodHeight)

        // Add height markers for education
        addHeightMarkers(to: scene, floodHeight: floodHeight)

        // Add realistic lighting
        addRealisticLighting(to: scene)

        // Add atmospheric effects
        addAtmosphericEffects(to: scene, floodHeight: floodHeight)

        return scene
    }
    
    // MARK: - Detailed Scene Creation Functions
    
    private func createGroundTexture() -> UIColor {
        // Create a more realistic ground texture
        return UIColor(red: 0.4, green: 0.3, blue: 0.2, alpha: 1.0) // Muddy brown
    }
    
    private func createRealisticWater(floodHeight: Double) -> SCNNode {
        let waterNode = SCNNode()
        
        // Create multiple water layers for depth
        for i in 0..<3 {
            let waterGeometry = SCNPlane(width: 20, height: 20)
            waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.4 - CGFloat(i) * 0.1)
            waterGeometry.firstMaterial?.isDoubleSided = true
            waterGeometry.firstMaterial?.transparency = 0.4 - CGFloat(i) * 0.1
            
            let layerNode = SCNNode(geometry: waterGeometry)
            layerNode.rotation = SCNVector4(1, 0, 0, -Float.pi/2)
            layerNode.position = SCNVector3(0, Float(floodHeight * 0.3048) - Float(i) * 0.1, 0)
            waterNode.addChildNode(layerNode)
        }
        
        // Add water surface with slight wave effect
        let surfaceGeometry = SCNPlane(width: 20, height: 20)
        surfaceGeometry.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.6)
        surfaceGeometry.firstMaterial?.isDoubleSided = true
        surfaceGeometry.firstMaterial?.transparency = 0.6
        
        let surfaceNode = SCNNode(geometry: surfaceGeometry)
        surfaceNode.rotation = SCNVector4(1, 0, 0, -Float.pi/2)
        surfaceNode.position = SCNVector3(0, Float(floodHeight * 0.3048), 0)
        waterNode.addChildNode(surfaceNode)
        
        return waterNode
    }
    
    private func addDetailedResidentialArea(to scene: SCNScene, floodHeight: Double) {
        // Create multiple houses with different flood impacts
        let houses = [
            (position: SCNVector3(-6, 0, -6), size: SCNVector3(3, 2.5, 2.5), flooded: floodHeight > 2.5),
            (position: SCNVector3(6, 0, -6), size: SCNVector3(2.5, 3, 2), flooded: floodHeight > 3),
            (position: SCNVector3(-6, 0, 6), size: SCNVector3(2, 2, 2), flooded: floodHeight > 2),
            (position: SCNVector3(6, 0, 6), size: SCNVector3(3.5, 3.5, 3), flooded: floodHeight > 3.5)
        ]
        
        for (index, house) in houses.enumerated() {
            let houseNode = createDetailedHouse(
                position: house.position,
                size: house.size,
                isFlooded: house.flooded,
                floodHeight: floodHeight,
                houseNumber: index + 1
            )
            scene.rootNode.addChildNode(houseNode)
        }
        
        // Add cars
        addCars(to: scene, floodHeight: floodHeight)
        
        // Add street furniture
        addStreetFurniture(to: scene, floodHeight: floodHeight)
        
        // Add trees and vegetation
        addVegetation(to: scene, floodHeight: floodHeight)
    }
    
    private func createDetailedHouse(position: SCNVector3, size: SCNVector3, isFlooded: Bool, floodHeight: Double, houseNumber: Int) -> SCNNode {
        let houseNode = SCNNode()
        
        // Main house structure
        let houseGeometry = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.1)
        houseGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor.brown
        let mainHouse = SCNNode(geometry: houseGeometry)
        mainHouse.position = SCNVector3(0, Float(size.y/2), 0)
        houseNode.addChildNode(mainHouse)
        
        // Roof
        let roofGeometry = SCNPyramid(width: CGFloat(size.x + 0.5), height: 1, length: CGFloat(size.z + 0.5))
        roofGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.gray : UIColor.red
        let roof = SCNNode(geometry: roofGeometry)
        roof.position = SCNVector3(0, Float(size.y/2 + 0.5), 0)
        houseNode.addChildNode(roof)
        
        // Windows (show damage if flooded)
        for i in 0..<3 {
            let windowGeometry = SCNBox(width: 0.3, height: 0.4, length: 0.05, chamferRadius: 0)
            windowGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.black : UIColor.cyan
            let window = SCNNode(geometry: windowGeometry)
            window.position = SCNVector3(Float(i - 1) * 0.8, 0.5, Float(size.z/2 + 0.1))
            houseNode.addChildNode(window)
        }
        
        // Door
        let doorGeometry = SCNBox(width: 0.6, height: 1.5, length: 0.1, chamferRadius: 0)
        doorGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.brown : UIColor(red: 0.4, green: 0.2, blue: 0.1, alpha: 1.0)
        let door = SCNNode(geometry: doorGeometry)
        door.position = SCNVector3(0, 0.25, Float(size.z/2 + 0.1))
        houseNode.addChildNode(door)
        
        // Flood damage indicators
        if isFlooded {
            // Water line on house
            let waterLineGeometry = SCNBox(width: CGFloat(size.x + 0.2), height: 0.1, length: CGFloat(size.z + 0.2), chamferRadius: 0)
            waterLineGeometry.firstMaterial?.diffuse.contents = UIColor.blue
            let waterLine = SCNNode(geometry: waterLineGeometry)
            waterLine.position = SCNVector3(0, Float(floodHeight * 0.3048) - Float(size.y/2), 0)
            houseNode.addChildNode(waterLine)
            
            // Damaged roof tiles
            let damageGeometry = SCNBox(width: 0.3, height: 0.1, length: 0.3, chamferRadius: 0)
            damageGeometry.firstMaterial?.diffuse.contents = UIColor.black
            let damage = SCNNode(geometry: damageGeometry)
            damage.position = SCNVector3(0.5, Float(size.y/2 + 0.3), 0.5)
            houseNode.addChildNode(damage)
        }
        
        houseNode.position = position
        return houseNode
    }
    
    private func addCars(to scene: SCNScene, floodHeight: Double) {
        let carPositions = [
            SCNVector3(-2, 0, -8),
            SCNVector3(2, 0, -8),
            SCNVector3(-8, 0, 2),
            SCNVector3(8, 0, 2)
        ]
        
        for (index, position) in carPositions.enumerated() {
            let carNode = createCar(position: position, isFlooded: floodHeight > 1.5, carNumber: index + 1)
            scene.rootNode.addChildNode(carNode)
        }
    }
    
    private func createCar(position: SCNVector3, isFlooded: Bool, carNumber: Int) -> SCNNode {
        let carNode = SCNNode()
        
        // Car body
        let bodyGeometry = SCNBox(width: 1.8, height: 0.8, length: 4, chamferRadius: 0.2)
        bodyGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor.red
        let body = SCNNode(geometry: bodyGeometry)
        body.position = SCNVector3(0, 0.4, 0)
        carNode.addChildNode(body)
        
        // Wheels
        for i in 0..<4 {
            let wheelGeometry = SCNCylinder(radius: 0.3, height: 0.2)
            wheelGeometry.firstMaterial?.diffuse.contents = UIColor.black
            let wheel = SCNNode(geometry: wheelGeometry)
            wheel.rotation = SCNVector4(0, 0, 1, Float.pi/2)
            let x = i < 2 ? -0.6 : 0.6
            let z = i % 2 == 0 ? -1.5 : 1.5
            wheel.position = SCNVector3(Float(x), 0.3, Float(z))
            carNode.addChildNode(wheel)
        }
        
        // Windshield
        let windshieldGeometry = SCNBox(width: 1.6, height: 0.6, length: 0.1, chamferRadius: 0)
        windshieldGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.black : UIColor.cyan
        let windshield = SCNNode(geometry: windshieldGeometry)
        windshield.position = SCNVector3(0, 0.8, 1.8)
        carNode.addChildNode(windshield)
        
        // Flood damage
        if isFlooded {
            // Water inside car
            let waterGeometry = SCNBox(width: 1.5, height: 0.3, length: 3.5, chamferRadius: 0)
            waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.7)
            let water = SCNNode(geometry: waterGeometry)
            water.position = SCNVector3(0, 0.2, 0)
            carNode.addChildNode(water)
        }
        
        carNode.position = position
        return carNode
    }
    
    private func addStreetFurniture(to scene: SCNScene, floodHeight: Double) {
        // Street lights
        for i in stride(from: -8, through: 8, by: 4) {
            let lightNode = createStreetLight(position: SCNVector3(Float(i), 0, -10), isFlooded: floodHeight > 2)
            scene.rootNode.addChildNode(lightNode)
        }
        
        // Mailboxes
        for i in stride(from: -6, through: 6, by: 3) {
            let mailboxNode = createMailbox(position: SCNVector3(Float(i), 0, -5), isFlooded: floodHeight > 1)
            scene.rootNode.addChildNode(mailboxNode)
        }
    }
    
    private func createStreetLight(position: SCNVector3, isFlooded: Bool) -> SCNNode {
        let lightNode = SCNNode()
        
        // Pole
        let poleGeometry = SCNCylinder(radius: 0.1, height: 3)
        poleGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor.gray
        let pole = SCNNode(geometry: poleGeometry)
        pole.position = SCNVector3(0, 1.5, 0)
        lightNode.addChildNode(pole)
        
        // Light fixture
        let lightGeometry = SCNBox(width: 0.4, height: 0.3, length: 0.4, chamferRadius: 0.1)
        lightGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.black : UIColor.yellow
        let light = SCNNode(geometry: lightGeometry)
        light.position = SCNVector3(0, 2.8, 0)
        lightNode.addChildNode(light)
        
        lightNode.position = position
        return lightNode
    }
    
    private func createMailbox(position: SCNVector3, isFlooded: Bool) -> SCNNode {
        let mailboxNode = SCNNode()
        
        // Post
        let postGeometry = SCNCylinder(radius: 0.05, height: 1.2)
        postGeometry.firstMaterial?.diffuse.contents = UIColor.brown
        let post = SCNNode(geometry: postGeometry)
        post.position = SCNVector3(0, 0.6, 0)
        mailboxNode.addChildNode(post)
        
        // Mailbox
        let boxGeometry = SCNBox(width: 0.3, height: 0.2, length: 0.4, chamferRadius: 0.05)
        boxGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor.blue
        let box = SCNNode(geometry: boxGeometry)
        box.position = SCNVector3(0, 1.1, 0)
        mailboxNode.addChildNode(box)
        
        mailboxNode.position = position
        return mailboxNode
    }
    
    private func addVegetation(to scene: SCNScene, floodHeight: Double) {
        let treePositions = [
            SCNVector3(-10, 0, -10),
            SCNVector3(10, 0, -10),
            SCNVector3(-10, 0, 10),
            SCNVector3(10, 0, 10),
            SCNVector3(0, 0, -12),
            SCNVector3(0, 0, 12)
        ]
        
        for (index, position) in treePositions.enumerated() {
            let treeNode = createTree(position: position, isFlooded: floodHeight > 2, treeNumber: index + 1)
            scene.rootNode.addChildNode(treeNode)
        }
    }
    
    private func createTree(position: SCNVector3, isFlooded: Bool, treeNumber: Int) -> SCNNode {
        let treeNode = SCNNode()
        
        // Trunk
        let trunkGeometry = SCNCylinder(radius: 0.3, height: 4)
        trunkGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor(red: 0.3, green: 0.15, blue: 0.05, alpha: 1.0) : UIColor.brown
        let trunk = SCNNode(geometry: trunkGeometry)
        trunk.position = SCNVector3(0, 2, 0)
        treeNode.addChildNode(trunk)
        
        // Foliage
        let foliageGeometry = SCNSphere(radius: 1.5)
        foliageGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor(red: 0.1, green: 0.3, blue: 0.1, alpha: 1.0) : UIColor.green
        let foliage = SCNNode(geometry: foliageGeometry)
        foliage.position = SCNVector3(0, 4.5, 0)
        treeNode.addChildNode(foliage)
        
        // Flood damage
        if isFlooded {
            // Water around base
            let waterGeometry = SCNCylinder(radius: 1, height: 0.2)
            waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.6)
            let water = SCNNode(geometry: waterGeometry)
            water.position = SCNVector3(0, 0.1, 0)
            treeNode.addChildNode(water)
            
            // Dead branches
            let branchGeometry = SCNBox(width: 0.1, height: 2, length: 0.1, chamferRadius: 0)
            branchGeometry.firstMaterial?.diffuse.contents = UIColor.black
            let branch = SCNNode(geometry: branchGeometry)
            branch.position = SCNVector3(0.5, 3, 0)
            treeNode.addChildNode(branch)
        }
        
        treeNode.position = position
        return treeNode
    }
    
    private func addFloatingDebris(to scene: SCNScene, floodHeight: Double) {
        if floodHeight < 1.0 { return }
        
        let debrisItems = [
            (position: SCNVector3(-3, Float(floodHeight * 0.3048) + 0.5, -3), type: "trash"),
            (position: SCNVector3(3, Float(floodHeight * 0.3048) + 0.3, 3), type: "wood"),
            (position: SCNVector3(0, Float(floodHeight * 0.3048) + 0.4, -5), type: "tire"),
            (position: SCNVector3(-5, Float(floodHeight * 0.3048) + 0.2, 0), type: "bottle")
        ]
        
        for debris in debrisItems {
            let debrisNode = createFloatingDebris(position: debris.position, type: debris.type)
            scene.rootNode.addChildNode(debrisNode)
        }
    }
    
    private func createFloatingDebris(position: SCNVector3, type: String) -> SCNNode {
        let debrisNode = SCNNode()
        
        switch type {
        case "trash":
            let geometry = SCNBox(width: 0.3, height: 0.2, length: 0.3, chamferRadius: 0.05)
            geometry.firstMaterial?.diffuse.contents = UIColor.darkGray
            debrisNode.geometry = geometry
        case "wood":
            let geometry = SCNBox(width: 0.1, height: 0.1, length: 1, chamferRadius: 0)
            geometry.firstMaterial?.diffuse.contents = UIColor.brown
            debrisNode.geometry = geometry
        case "tire":
            let geometry = SCNTorus(ringRadius: 0.4, pipeRadius: 0.1)
            geometry.firstMaterial?.diffuse.contents = UIColor.black
            debrisNode.geometry = geometry
        case "bottle":
            let geometry = SCNCylinder(radius: 0.1, height: 0.3)
            geometry.firstMaterial?.diffuse.contents = UIColor.green
            debrisNode.geometry = geometry
        default:
            let geometry = SCNBox(width: 0.2, height: 0.2, length: 0.2, chamferRadius: 0)
            geometry.firstMaterial?.diffuse.contents = UIColor.gray
            debrisNode.geometry = geometry
        }
        
        debrisNode.position = position
        return debrisNode
    }
    
    private func addRealisticLighting(to scene: SCNScene) {
        // Main light
        let mainLight = SCNNode()
        mainLight.light = SCNLight()
        mainLight.light!.type = .directional
        mainLight.light!.intensity = 1000
        mainLight.light!.color = UIColor.white
        mainLight.position = SCNVector3(5, 10, 5)
        mainLight.rotation = SCNVector4(1, 0, 0, -Float.pi/4)
        scene.rootNode.addChildNode(mainLight)
        
        // Ambient light
        let ambientLight = SCNNode()
        ambientLight.light = SCNLight()
        ambientLight.light!.type = .ambient
        ambientLight.light!.intensity = 200
        ambientLight.light!.color = UIColor(white: 0.8, alpha: 1.0)
        scene.rootNode.addChildNode(ambientLight)
    }
    
    private func addAtmosphericEffects(to scene: SCNScene, floodHeight: Double) {
        // Add fog for atmospheric effect
        scene.fogStartDistance = 15
        scene.fogEndDistance = 30
        scene.fogColor = UIColor(red: 0.7, green: 0.8, blue: 1.0, alpha: 1.0)
        
        // Add particles for rain effect if flood is high
        if floodHeight > 5 {
            addRainEffect(to: scene)
        }
    }
    
    private func addRainEffect(to scene: SCNScene) {
        // Simple rain effect using small boxes
        for _ in 0..<50 {
            let rainGeometry = SCNBox(width: 0.01, height: 0.3, length: 0.01, chamferRadius: 0)
            rainGeometry.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.6)
            let rainDrop = SCNNode(geometry: rainGeometry)
            rainDrop.position = SCNVector3(
                Float.random(in: -10...10),
                Float.random(in: 5...15),
                Float.random(in: -10...10)
            )
            scene.rootNode.addChildNode(rainDrop)
        }
    }
    
    // MARK: - Educational Reference Objects
    
    private func addPeopleForScale(to scene: SCNScene, floodHeight: Double) {
        let peoplePositions = [
            SCNVector3(-4, 0, -4),  // Person 1 - near house
            SCNVector3(4, 0, -4),   // Person 2 - near car
            SCNVector3(0, 0, 4),    // Person 3 - center
            SCNVector3(-8, 0, 0),   // Person 4 - near tree
            SCNVector3(8, 0, 0)     // Person 5 - near street light
        ]
        
        for (index, position) in peoplePositions.enumerated() {
            let personNode = createPerson(position: position, floodHeight: floodHeight, personNumber: index + 1)
            personNode.name = "person_\(index)"
            scene.rootNode.addChildNode(personNode)
        }
    }
    
    private func createPerson(position: SCNVector3, floodHeight: Double, personNumber: Int) -> SCNNode {
        let personNode = SCNNode()
        
        // Person height is approximately 5.5 feet (1.68 meters)
        let personHeight: Float = 1.68
        let floodHeightMeters = Float(floodHeight * 0.3048)
        let isFlooded = floodHeightMeters > personHeight * 0.5 // Flooded if water is above waist
        
        // Head
        let headGeometry = SCNSphere(radius: 0.15)
        headGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor(red: 0.9, green: 0.8, blue: 0.7, alpha: 1.0)
        let head = SCNNode(geometry: headGeometry)
        head.position = SCNVector3(0, personHeight - 0.15, 0)
        personNode.addChildNode(head)
        
        // Body
        let bodyGeometry = SCNCylinder(radius: 0.12, height: 0.8)
        bodyGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor.blue
        let body = SCNNode(geometry: bodyGeometry)
        body.position = SCNVector3(0, personHeight - 0.6, 0)
        personNode.addChildNode(body)
        
        // Arms
        for i in 0..<2 {
            let armGeometry = SCNCylinder(radius: 0.04, height: 0.6)
            armGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor(red: 0.9, green: 0.8, blue: 0.7, alpha: 1.0)
            let arm = SCNNode(geometry: armGeometry)
            arm.rotation = SCNVector4(0, 0, 1, Float.pi/2)
            let x = i == 0 ? -0.2 : 0.2
            arm.position = SCNVector3(Float(x), personHeight - 0.4, 0)
            personNode.addChildNode(arm)
        }
        
        // Legs
        for i in 0..<2 {
            let legGeometry = SCNCylinder(radius: 0.06, height: 0.8)
            legGeometry.firstMaterial?.diffuse.contents = isFlooded ? UIColor.darkGray : UIColor.black
            let leg = SCNNode(geometry: legGeometry)
            let x = i == 0 ? -0.08 : 0.08
            leg.position = SCNVector3(Float(x), personHeight/2 - 0.4, 0)
            personNode.addChildNode(leg)
        }
        
        // Flood effects
        if isFlooded {
            // Water around person
            let waterGeometry = SCNCylinder(radius: 0.3, height: 0.1)
            waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.6)
            let water = SCNNode(geometry: waterGeometry)
            water.position = SCNVector3(0, 0.05, 0)
            personNode.addChildNode(water)
            
            // Person struggling (arms raised)
            personNode.rotation = SCNVector4(0, 0, 1, Float.pi/12)
        }
        
        personNode.position = position
        return personNode
    }
    
    private func addHeightMarkers(to scene: SCNScene, floodHeight: Double) {
        // Add height markers every 2 feet for educational reference
        for i in stride(from: 0, through: Int(floodHeight) + 2, by: 2) {
            let markerNode = createHeightMarker(height: Double(i), floodHeight: floodHeight)
            scene.rootNode.addChildNode(markerNode)
        }
    }
    
    private func createHeightMarker(height: Double, floodHeight: Double) -> SCNNode {
        let markerNode = SCNNode()
        
        // Marker post
        let postGeometry = SCNCylinder(radius: 0.05, height: 0.1)
        postGeometry.firstMaterial?.diffuse.contents = height <= floodHeight ? UIColor.red : UIColor.white
        let post = SCNNode(geometry: postGeometry)
        post.position = SCNVector3(0, Float(height * 0.3048), 0)
        markerNode.addChildNode(post)
        
        // Height label (using a small box to represent text)
        let labelGeometry = SCNBox(width: 0.3, height: 0.1, length: 0.05, chamferRadius: 0.02)
        labelGeometry.firstMaterial?.diffuse.contents = height <= floodHeight ? UIColor.red : UIColor.white
        let label = SCNNode(geometry: labelGeometry)
        label.position = SCNVector3(0.2, Float(height * 0.3048), 0)
        markerNode.addChildNode(label)
        
        // Water level indicator
        if height <= floodHeight {
            let waterGeometry = SCNCylinder(radius: 0.08, height: 0.05)
            waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.8)
            let water = SCNNode(geometry: waterGeometry)
            water.position = SCNVector3(0, Float(height * 0.3048) - 0.025, 0)
            markerNode.addChildNode(water)
        }
        
        // Position markers around the scene
        let positions = [
            SCNVector3(-12, 0, -12),
            SCNVector3(12, 0, -12),
            SCNVector3(-12, 0, 12),
            SCNVector3(12, 0, 12)
        ]
        
        let randomPosition = positions.randomElement() ?? SCNVector3(0, 0, 0)
        markerNode.position = randomPosition
        
        return markerNode
    }
    
    // MARK: - Car Evacuation Simulation
    
    private func addCarEvacuationSimulation(to scene: SCNScene, floodHeight: Double) {
        // Create evacuation scenario with multiple cars
        let evacuationCars = createEvacuationCars(floodHeight: floodHeight)
        
        for car in evacuationCars {
            scene.rootNode.addChildNode(car)
        }
        
        // Add evacuation route visualization
        addEvacuationRouteVisualization(to: scene, floodHeight: floodHeight)
    }
    
    private func createEvacuationCars(floodHeight: Double) -> [SCNNode] {
        var cars: [SCNNode] = []
        
        // Different car positions and flood impact levels
        let carScenarios = [
            (position: SCNVector3(-8, 0, -8), carType: "sedan", floodLevel: 0.5),
            (position: SCNVector3(-4, 0, -8), carType: "suv", floodLevel: 1.0),
            (position: SCNVector3(0, 0, -8), carType: "truck", floodLevel: 1.5),
            (position: SCNVector3(4, 0, -8), carType: "sedan", floodLevel: 2.0),
            (position: SCNVector3(8, 0, -8), carType: "suv", floodLevel: 2.5)
        ]
        
        for (index, scenario) in carScenarios.enumerated() {
            let carNode = createEvacuationCar(
                position: scenario.position,
                carType: scenario.carType,
                floodLevel: scenario.floodLevel,
                currentFloodHeight: floodHeight,
                carNumber: index + 1
            )
            cars.append(carNode)
        }
        
        return cars
    }
    
    private func createEvacuationCar(position: SCNVector3, carType: String, floodLevel: Double, currentFloodHeight: Double, carNumber: Int) -> SCNNode {
        let carNode = SCNNode()
        
        // Car dimensions based on type
        let (width, height, length) = getCarDimensions(for: carType)
        
        // Main car body
        let bodyGeometry = SCNBox(width: CGFloat(width), height: CGFloat(height), length: CGFloat(length), chamferRadius: 0.1)
        bodyGeometry.firstMaterial?.diffuse.contents = getCarColor(for: carType)
        let body = SCNNode(geometry: bodyGeometry)
        body.position = SCNVector3(0, height/2, 0)
        carNode.addChildNode(body)
        
        // Wheels
        for i in 0..<4 {
            let wheelGeometry = SCNCylinder(radius: 0.2, height: 0.15)
            wheelGeometry.firstMaterial?.diffuse.contents = UIColor.black
            let wheel = SCNNode(geometry: wheelGeometry)
            wheel.rotation = SCNVector4(0, 0, 1, Float.pi/2)
            let x = i < 2 ? -width/2 + 0.3 : width/2 - 0.3
            let z = i % 2 == 0 ? -length/2 + 0.3 : length/2 - 0.3
            wheel.position = SCNVector3(Float(x), 0.1, Float(z))
            carNode.addChildNode(wheel)
        }
        
        // Windshield
        let windshieldGeometry = SCNBox(width: CGFloat(width * 0.8), height: CGFloat(height * 0.6), length: 0.05, chamferRadius: 0)
        windshieldGeometry.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.7)
        let windshield = SCNNode(geometry: windshieldGeometry)
        windshield.position = SCNVector3(0, height * 0.7, length/2 - 0.1)
        carNode.addChildNode(windshield)
        
        // Determine car behavior based on flood level
        let floodHeightMeters = Float(currentFloodHeight * 0.3048)
        let carFloodLevel = Float(floodLevel * 0.3048)
        
        if floodHeightMeters >= carFloodLevel {
            // Car is affected by flood
            if floodHeightMeters >= carFloodLevel + 0.3 {
                // Car is floating or submerged
                carNode.position = SCNVector3(position.x, floodHeightMeters - carFloodLevel, position.z)
                
                // Add floating effect
                let floatingAction = SCNAction.sequence([
                    SCNAction.moveBy(x: 0, y: 0.1, z: 0, duration: 2.0),
                    SCNAction.moveBy(x: 0, y: -0.1, z: 0, duration: 2.0)
                ])
                carNode.runAction(SCNAction.repeatForever(floatingAction))
                
                // Water inside car
                let waterGeometry = SCNBox(width: CGFloat(width * 0.9), height: CGFloat(height * 0.4), length: CGFloat(length * 0.9), chamferRadius: 0)
                waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.6)
                let water = SCNNode(geometry: waterGeometry)
                water.position = SCNVector3(0, height * 0.2, 0)
                carNode.addChildNode(water)
                
                // Car is damaged
                body.geometry?.firstMaterial?.diffuse.contents = UIColor.darkGray
                windshield.geometry?.firstMaterial?.diffuse.contents = UIColor.black
                
            } else if floodHeightMeters >= carFloodLevel {
                // Car is stuck in water
                carNode.position = SCNVector3(position.x, 0.1, position.z)
                
                // Water around car
                let waterGeometry = SCNCylinder(radius: 0.8, height: 0.1)
                waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.5)
                let water = SCNNode(geometry: waterGeometry)
                water.position = SCNVector3(0, 0.05, 0)
                carNode.addChildNode(water)
                
                // Car struggles to move (slight rotation)
                let struggleAction = SCNAction.sequence([
                    SCNAction.rotateBy(x: 0, y: 0, z: 0.1, duration: 1.0),
                    SCNAction.rotateBy(x: 0, y: 0, z: -0.1, duration: 1.0)
                ])
                carNode.runAction(SCNAction.repeatForever(struggleAction))
                
            }
        } else {
            // Car is safe and can evacuate
            carNode.position = position
            
            // Add evacuation movement
            let evacuationAction = SCNAction.sequence([
                SCNAction.moveBy(x: 0, y: 0, z: 2, duration: 3.0),
                SCNAction.moveBy(x: 2, y: 0, z: 0, duration: 2.0),
                SCNAction.moveBy(x: 0, y: 0, z: -2, duration: 3.0)
            ])
            carNode.runAction(SCNAction.repeatForever(evacuationAction))
        }
        
        // Add status indicator
        let statusGeometry = SCNSphere(radius: 0.2)
        statusGeometry.firstMaterial?.diffuse.contents = getCarStatusColor(floodHeight: currentFloodHeight, carFloodLevel: floodLevel)
        let statusIndicator = SCNNode(geometry: statusGeometry)
        statusIndicator.position = SCNVector3(0, height + 0.5, 0)
        carNode.addChildNode(statusIndicator)
        
        return carNode
    }
    
    private func getCarDimensions(for carType: String) -> (width: Float, height: Float, length: Float) {
        switch carType {
        case "sedan":
            return (1.8, 0.6, 4.5)
        case "suv":
            return (2.0, 0.8, 5.0)
        case "truck":
            return (2.2, 0.9, 6.0)
        default:
            return (1.8, 0.6, 4.5)
        }
    }
    
    private func getCarColor(for carType: String) -> UIColor {
        switch carType {
        case "sedan":
            return UIColor.red
        case "suv":
            return UIColor.blue
        case "truck":
            return UIColor.green
        default:
            return UIColor.gray
        }
    }
    
    private func getCarStatusColor(floodHeight: Double, carFloodLevel: Double) -> UIColor {
        if floodHeight >= carFloodLevel + 0.3 {
            return UIColor.red // Submerged/floating
        } else if floodHeight >= carFloodLevel {
            return UIColor.orange // Stuck in water
        } else {
            return UIColor.green // Safe/evacuating
        }
    }
    
    private func addEvacuationRouteVisualization(to scene: SCNScene, floodHeight: Double) {
        // Create evacuation route markers
        let routePoints = [
            SCNVector3(-8, 0.1, -6),
            SCNVector3(-4, 0.1, -4),
            SCNVector3(0, 0.1, -2),
            SCNVector3(4, 0.1, 0),
            SCNVector3(8, 0.1, 2)
        ]
        
        for (index, point) in routePoints.enumerated() {
            let markerGeometry = SCNSphere(radius: 0.1)
            markerGeometry.firstMaterial?.diffuse.contents = floodHeight > 1.0 ? UIColor.red : UIColor.green
            let marker = SCNNode(geometry: markerGeometry)
            marker.position = point
            scene.rootNode.addChildNode(marker)
            
            // Connect route with lines
            if index < routePoints.count - 1 {
                let nextPoint = routePoints[index + 1]
                let lineGeometry = SCNCylinder(radius: 0.05, height: CGFloat(simd_distance(simd_float3(point), simd_float3(nextPoint))))
                lineGeometry.firstMaterial?.diffuse.contents = floodHeight > 1.0 ? UIColor.red : UIColor.green
                let line = SCNNode(geometry: lineGeometry)
                line.position = SCNVector3(
                    (point.x + nextPoint.x) / 2,
                    0.1,
                    (point.z + nextPoint.z) / 2
                )
                line.rotation = SCNVector4(0, 0, 1, Float.pi/2)
                scene.rootNode.addChildNode(line)
            }
        }
    }
}

// MARK: - Scene View Wrapper
struct SceneView: UIViewRepresentable {
    let scene: SCNScene

    func makeUIView(context: Context) -> SCNView {
        let sceneView = SCNView()
        sceneView.allowsCameraControl = true
        sceneView.autoenablesDefaultLighting = true
        sceneView.backgroundColor = UIColor(red: 0.53, green: 0.81, blue: 0.98, alpha: 1.0)
        sceneView.antialiasingMode = .multisampling4X
        sceneView.scene = scene
        // Point at the camera node embedded in the scene
        sceneView.pointOfView = scene.rootNode.childNode(withName: "mainCamera", recursively: false)
        return sceneView
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        guard uiView.scene !== scene else { return }
        uiView.scene = scene
        uiView.pointOfView = scene.rootNode.childNode(withName: "mainCamera", recursively: false)
    }
}

// MARK: - Damage Assessment View
struct DamageAssessmentView: View {
    let floodHeight: Double
    let scenario: ARFloodVisualizerView.FloodScenario
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Flood Damage Assessment")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Estimated impact at \(floodHeight, specifier: "%.1f") feet")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top)
                    
                    // Risk Level
                    HStack {
                        Text("Risk Level:")
                            .font(.headline)
                        Spacer()
                        Text(riskLevel)
                            .font(.headline)
                            .foregroundColor(riskColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(riskColor.opacity(0.2))
                            .cornerRadius(8)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(12)
                    
                    // Damage Categories
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Potential Damage")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        ForEach(damageCategories, id: \.category) { damage in
                            DamageCategoryRow(damage: damage)
                        }
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    
                    // Recommendations
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Immediate Actions")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        ForEach(recommendations, id: \.self) { recommendation in
                            HStack(alignment: .top) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.orange)
                                    .padding(.top, 2)
                                Text(recommendation)
                                    .font(.subheadline)
                                Spacer()
                            }
                        }
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(12)
                    
                    Spacer()
                }
                .padding()
            }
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
    
    private var riskLevel: String {
        switch floodHeight {
        case 0..<3: return "LOW"
        case 3..<6: return "MODERATE"
        case 6..<12: return "HIGH"
        default: return "EXTREME"
        }
    }
    
    private var riskColor: Color {
        switch floodHeight {
        case 0..<3: return .green
        case 3..<6: return .yellow
        case 6..<12: return .orange
        default: return .red
        }
    }
    
    private var damageCategories: [DamageCategory] {
        var categories: [DamageCategory] = []
        
        if floodHeight >= 1.0 {
            categories.append(DamageCategory(
                category: "Basement/First Floor",
                severity: floodHeight >= 6 ? "Severe" : floodHeight >= 3 ? "Moderate" : "Minor",
                description: "Water damage to flooring, walls, and electrical systems"
            ))
        }
        
        if floodHeight >= 3.0 {
            categories.append(DamageCategory(
                category: "Furniture & Appliances",
                severity: floodHeight >= 6 ? "Severe" : "Moderate",
                description: "Most furniture and appliances will be damaged or destroyed"
            ))
        }
        
        if floodHeight >= 6.0 {
            categories.append(DamageCategory(
                category: "Structural Damage",
                severity: "Severe",
                description: "Potential foundation and structural damage"
            ))
        }
        
        return categories
    }
    
    private var recommendations: [String] {
        var recs: [String] = []
        
        if floodHeight >= 1.0 {
            recs.append("Move valuables to higher ground immediately")
            recs.append("Turn off electricity at the main breaker")
        }
        
        if floodHeight >= 3.0 {
            recs.append("Evacuate to higher ground if safe to do so")
            recs.append("Contact emergency services")
        }
        
        if floodHeight >= 6.0 {
            recs.append("EVACUATE IMMEDIATELY - Do not enter flooded areas")
            recs.append("Call 911 for emergency assistance")
        }
        
        return recs
    }
}

struct DamageCategory {
    let category: String
    let severity: String
    let description: String
}

struct DamageCategoryRow: View {
    let damage: DamageCategory
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(damage.category)
                    .font(.headline)
                Spacer()
                Text(damage.severity)
                    .font(.caption)
                    .foregroundColor(severityColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(severityColor.opacity(0.2))
                    .cornerRadius(6)
            }
            Text(damage.description)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
    
    private var severityColor: Color {
        switch damage.severity {
        case "Minor": return .green
        case "Moderate": return .yellow
        case "Severe": return .red
        default: return .gray
        }
    }
}

// MARK: - Flood Info View
struct FloodInfoView: View {
    let floodHeight: Double
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Flood Simulation Information")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .padding(.top)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Current Simulation")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("Flood Height: \(floodHeight, specifier: "%.1f") feet")
                            .font(.headline)
                        
                        Text("This simulation shows the potential impact of flood waters at the specified height. The blue plane represents the water level, while the reference objects help you understand the scale of the flooding.")
                            .font(.body)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How to Use")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("• Pinch to zoom in/out")
                            Text("• Drag to rotate the view")
                            Text("• Use two fingers to pan around")
                            Text("• Tap the play button to see flood animation")
                        }
                        .font(.body)
                    }
                    .padding()
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(12)
                    
                    Spacer()
                }
                .padding()
            }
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

