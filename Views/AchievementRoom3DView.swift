import SwiftUI
import SceneKit

// MARK: - 3D Achievement Room
struct AchievementRoom3DView: View {
    let achievements: [Achievement]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text("🏆 Achievement Hall")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Your trophy collection")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                
                AchievementRoom3DSceneView(achievements: achievements)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.1))
                    .cornerRadius(12)
                    .padding()
            }
            .navigationTitle("Achievements")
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

struct AchievementRoom3DSceneView: UIViewRepresentable {
    let achievements: [Achievement]
    
    func makeUIView(context: Context) -> SCNView {
        let sceneView = SCNView()
        sceneView.scene = createAchievementRoom()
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
        // Update scene if needed
    }
    
    private func createAchievementRoom() -> SCNScene {
        let scene = SCNScene()
        
        // Create room floor
        let floorGeometry = SCNPlane(width: 20, height: 20)
        floorGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.2, green: 0.2, blue: 0.3, alpha: 1.0)
        let floor = SCNNode(geometry: floorGeometry)
        floor.rotation = SCNVector4(1, 0, 0, -Float.pi/2)
        scene.rootNode.addChildNode(floor)
        
        // Create walls
        createWalls(scene: scene)
        
        // Create achievement pedestals
        createAchievementPedestals(scene: scene)
        
        // Add lighting
        addLighting(scene: scene)
        
        return scene
    }
    
    private func createWalls(scene: SCNScene) {
        // Back wall
        let backWallGeometry = SCNPlane(width: 20, height: 10)
        backWallGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.1, green: 0.1, blue: 0.2, alpha: 1.0)
        let backWall = SCNNode(geometry: backWallGeometry)
        backWall.position = SCNVector3(0, 5, -10)
        scene.rootNode.addChildNode(backWall)
        
        // Side walls
        let sideWallGeometry = SCNPlane(width: 20, height: 10)
        sideWallGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.1, green: 0.1, blue: 0.2, alpha: 1.0)
        
        let leftWall = SCNNode(geometry: sideWallGeometry)
        leftWall.position = SCNVector3(-10, 5, 0)
        leftWall.rotation = SCNVector4(0, 1, 0, Float.pi/2)
        scene.rootNode.addChildNode(leftWall)
        
        let rightWall = SCNNode(geometry: sideWallGeometry)
        rightWall.position = SCNVector3(10, 5, 0)
        rightWall.rotation = SCNVector4(0, 1, 0, -Float.pi/2)
        scene.rootNode.addChildNode(rightWall)
    }
    
    private func createAchievementPedestals(scene: SCNScene) {
        let unlockedAchievements = achievements.filter { $0.isUnlocked }
        let lockedAchievements = achievements.filter { !$0.isUnlocked }
        
        // Create pedestals for unlocked achievements
        for (index, achievement) in unlockedAchievements.enumerated() {
            let pedestal = createPedestal(isUnlocked: true, achievement: achievement)
            let x = Float(index % 4) * 4.0 - 6.0
            let z = Float(index / 4) * 4.0 - 6.0
            pedestal.position = SCNVector3(x, 0, z)
            scene.rootNode.addChildNode(pedestal)
        }
        
        // Create pedestals for locked achievements
        for (index, achievement) in lockedAchievements.enumerated() {
            let pedestal = createPedestal(isUnlocked: false, achievement: achievement)
            let x = Float((index + unlockedAchievements.count) % 4) * 4.0 - 6.0
            let z = Float((index + unlockedAchievements.count) / 4) * 4.0 - 6.0
            pedestal.position = SCNVector3(x, 0, z)
            scene.rootNode.addChildNode(pedestal)
        }
    }
    
    private func createPedestal(isUnlocked: Bool, achievement: Achievement) -> SCNNode {
        let pedestalNode = SCNNode()
        
        // Pedestal base
        let baseGeometry = SCNCylinder(radius: 1.0, height: 0.2)
        baseGeometry.firstMaterial?.diffuse.contents = isUnlocked ? UIColor.gold : UIColor.gray
        let base = SCNNode(geometry: baseGeometry)
        base.position = SCNVector3(0, 0.1, 0)
        pedestalNode.addChildNode(base)
        
        // Pedestal column
        let columnGeometry = SCNCylinder(radius: 0.3, height: 2.0)
        columnGeometry.firstMaterial?.diffuse.contents = isUnlocked ? UIColor.gold : UIColor.gray
        let column = SCNNode(geometry: columnGeometry)
        column.position = SCNVector3(0, 1.1, 0)
        pedestalNode.addChildNode(column)
        
        // Trophy/achievement
        let trophyGeometry = SCNBox(width: 0.8, height: 0.8, length: 0.8, chamferRadius: 0.1)
        trophyGeometry.firstMaterial?.diffuse.contents = isUnlocked ? getAchievementColor(achievement) : UIColor.darkGray
        let trophy = SCNNode(geometry: trophyGeometry)
        trophy.position = SCNVector3(0, 2.2, 0)
        pedestalNode.addChildNode(trophy)
        
        // Add glow effect for unlocked achievements
        if isUnlocked {
            let glowGeometry = SCNCylinder(radius: 1.5, height: 0.1)
            glowGeometry.firstMaterial?.diffuse.contents = UIColor.yellow.withAlphaComponent(0.3)
            let glow = SCNNode(geometry: glowGeometry)
            glow.position = SCNVector3(0, 0.05, 0)
            pedestalNode.addChildNode(glow)
            
            // Add rotation animation
            let rotation = SCNAction.rotateBy(x: 0, y: CGFloat(Float.pi * 2), z: 0, duration: 10)
            let repeatRotation = SCNAction.repeatForever(rotation)
            trophy.runAction(repeatRotation)
        }
        
        return pedestalNode
    }
    
    private func getAchievementColor(_ achievement: Achievement) -> UIColor {
        switch achievement.title {
        case "First Steps": return .green
        case "Safety First": return .red
        case "Financial Wizard": return .systemGreen
        case "Recovery Master": return .blue
        case "Community Helper": return .purple
        case "Streak Master": return .orange
        case "Flood Warrior": return .systemBlue
        case "Recovery Legend": return .systemYellow
        default: return .gold
        }
    }
    
    private func addLighting(scene: SCNScene) {
        // Ambient light
        let ambientLight = SCNLight()
        ambientLight.type = .ambient
        ambientLight.color = UIColor.white
        ambientLight.intensity = 300
        let ambientNode = SCNNode()
        ambientNode.light = ambientLight
        scene.rootNode.addChildNode(ambientNode)
        
        // Directional light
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
}

extension UIColor {
    static let gold = UIColor(red: 1.0, green: 0.84, blue: 0.0, alpha: 1.0)
}
