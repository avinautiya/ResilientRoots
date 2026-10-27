import SwiftUI
import SceneKit
import simd

struct ARFloodVisualizerView: View {
    enum FloodScenario: String, CaseIterable {
        case minor = "Shallow", moderate = "Rising", major = "Deep", catastrophic = "Extreme"
        var heightRange: ClosedRange<Double> {
            switch self { case .minor: return 0...3; case .moderate: return 3...6; case .major: return 6...12; case .catastrophic: return 12...20 }
        }
        var color: Color { .teal }
    }
    var body: some View { FloodLabView(vehicleMode: false, initialDepth: 2) }
}

struct Flood3DVisualizationView: View {
    let floodHeight: Double
    var body: some View { FloodLabView(vehicleMode: false, initialDepth: floodHeight) }
}

/// The two labs share a metre-based scene and update it in place.
struct FloodLabView: View {
    let vehicleMode: Bool
    let initialDepth: Double
    @Environment(\.dismiss) private var dismiss
    @State private var depth: Double
    @State private var playing = true
    @State private var camera = 0
    @State private var showScale = true
    @State private var showingImpact = false
    @State private var showingARWaterline = false
    @StateObject private var forecast = JaxOutlookStore()
    @State private var forecastPlace = JaxPlace.places[0]
    @State private var forecastHour = 0.0
    private var selectedForecast: JaxHour? {
        guard let hours = forecast.outlook?.hours, !hours.isEmpty else { return nil }
        return hours[min(Int(forecastHour), hours.count - 1)]
    }
    init(vehicleMode: Bool, initialDepth: Double) {
        self.vehicleMode = vehicleMode
        self.initialDepth = initialDepth
        _depth = State(initialValue: initialDepth)
    }
    private let ink = AppPalette.ink
    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(vehicleMode ? "VEHICLE FLOOD VIEW" : "FLOOD VISUALIZER")
                                .font(.system(.caption, design: .monospaced).weight(.bold)).tracking(2).foregroundStyle(AppPalette.ink)
                            Text(vehicleMode ? "When the road disappears." : "See water in context.")
                                .font(AppType.heading(28)).foregroundStyle(ink)
                            Text(vehicleMode ? "Compare a sedan, SUV and pickup at the same water level." : "A Jacksonville-inspired street at metre scale. This is a schematic, not a surveyed flood map.")
                                .font(.system(.subheadline, design: .default)).foregroundStyle(AppPalette.ink)
                        }
                        if !vehicleMode {
                            Button { showingARWaterline = true } label: {
                                HStack { Image(systemName: "arkit"); Text("Place a life-size AR waterline"); Spacer(); Image(systemName: "arrow.up.right") }
                                    .font(AppType.label(14)).padding(16).foregroundStyle(AppPalette.paper).background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 12))
                            }.buttonStyle(.plain)
                        }
                        forecastPanel
                        ZStack(alignment: .topLeading) {
                            FloodWorldView(depth: depth, vehicleMode: vehicleMode, playing: playing, cameraPreset: camera, showScale: showScale, forecastRainMM: selectedForecast?.rain6hMM)
                            HStack(spacing: 6) {
                                Circle().fill(playing ? AppPalette.ink : AppPalette.ink).frame(width: 6, height: 6)
                                Text(playing ? "DEPTH ILLUSTRATION" : "PAUSED").font(.system(.caption2, design: .monospaced).weight(.bold)).tracking(1)
                            }
                            .padding(10).background(AppPalette.paper, in: RoundedRectangle(cornerRadius: 8)).padding(14).allowsHitTesting(false)
                            VStack {
                                Spacer()
                                Text("Drag to orbit · Pinch to zoom")
                                    .font(.system(.caption2, design: .monospaced)).padding(8).background(AppPalette.paper, in: RoundedRectangle(cornerRadius: 8))
                            }.frame(maxWidth: .infinity).padding(12).allowsHitTesting(false)
                        }
                        .frame(height: max(300, min(440, proxy.size.height * 0.49)))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        HStack {
                            Label("Illustrated depth", systemImage: "water.waves").font(.system(.headline, design: .default))
                            Spacer()
                            Text("\(depth, specifier: "%.1f") ft").font(.title2.bold().monospacedDigit())
                            Text("\(depth * 0.3048, specifier: "%.2f") m").font(.system(.caption, design: .monospaced)).foregroundStyle(AppPalette.ink)
                        }
                        Text("Street-level water depth is not available from these feeds. The depth below is selected by you, not predicted from the tide gauge.")
                            .font(AppType.body(12)).foregroundStyle(AppPalette.ink.opacity(0.75))
                        HStack(spacing: 8) {
                            ForEach(vehicleMode ? [0.0, 0.5, 2, 4] : [0.0, 2, 6, 12], id: \.self) { value in
                                Button("\(value, specifier: "%g") ft") { depth = value }
                                    .buttonStyle(.bordered).tint(AppPalette.ink).frame(maxWidth: .infinity)
                            }
                        }
                        HStack {
                            Button { playing.toggle() } label: { Label(playing ? "Pause" : "Play", systemImage: playing ? "pause.fill" : "play.fill") }
                            Spacer()
                            Button { camera = (camera + 1) % 3 } label: { Label("View", systemImage: "viewfinder") }
                            Spacer()
                            Button { showScale.toggle() } label: { Label("Scale", systemImage: "ruler") }
                                .tint(showScale ? AppPalette.accent : .secondary)
                        }.font(.system(.subheadline, design: .default).weight(.semibold)).buttonStyle(.borderless)
                        VStack(alignment: .leading, spacing: 6) {
                            Label(depth == 0 ? "Dry reference" : "Floodwater is hazardous", systemImage: depth == 0 ? "ruler" : "exclamationmark.triangle.fill")
                                .font(.system(.subheadline, design: .default).bold()).foregroundStyle(depth == 0 ? AppPalette.ink : AppPalette.ink)
                            Text(vehicleMode ? "Illustrative comparison, not a vehicle clearance test. Never drive into floodwater; depth, road damage and current can be hidden." : "One scene unit equals one metre. Water depth is measured above the road. This is an illustration, not a forecast or structural damage model.")
                                .font(.system(.caption, design: .monospaced)).foregroundStyle(AppPalette.ink).fixedSize(horizontal: false, vertical: true)
                        }.padding(14).frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppPalette.paper, in: RoundedRectangle(cornerRadius: 8))
                        if !vehicleMode {
                            Button { showingImpact = true } label: {
                                Label("Explore potential building impacts", systemImage: "house.lodge")
                                    .font(.system(.subheadline, design: .default).weight(.semibold))
                            }.tint(AppPalette.ink)
                        }
                    }.padding(20)
                }.background(AppPalette.paper)
            }
            .navigationTitle(vehicleMode ? "Vehicles in floodwater" : "Flood visualizer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
        }
        .preferredColorScheme(.light)
        .task(id: forecastPlace) { forecastHour = 0; await forecast.load(place: forecastPlace) }
        .sheet(isPresented: $showingARWaterline) { FloodWaterlineARView() }
        .sheet(isPresented: $showingImpact) {
            DamageAssessmentView(floodHeight: depth, scenario: depth < 3 ? .minor : depth < 6 ? .moderate : depth < 12 ? .major : .catastrophic)
        }
    }
    private var forecastPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Weather at this time").font(AppType.heading(18))
                Spacer()
                Button { Task { await forecast.load(place: forecastPlace) } } label: { Image(systemName: "arrow.clockwise").frame(width: 44, height: 44) }
                    .disabled(forecast.loading).accessibilityLabel("Refresh weather forecast")
            }
            Picker("Forecast place", selection: $forecastPlace) { ForEach(JaxPlace.places) { Text($0.name).tag($0) } }.pickerStyle(.menu)
            if forecast.loading { ProgressView("Loading official weather data…") }
            if let error = forecast.error { Text(error).font(AppType.body(12)) }
            if let result = forecast.outlook, let selected = selectedForecast {
                ForecastHourPicker(hours: result.hours, hour: $forecastHour)
                HStack {
                    Label(String(format: "%.2f in / 6 hr", selected.rain6hMM / 25.4), systemImage: "cloud.rain")
                    Spacer()
                    Label(String(format: "%.0f mph wind", selected.windKPH / 1.609344), systemImage: "wind")
                }.font(AppType.label(12))
                Text("NWS forecast for \(forecastPlace.name) · issued \(result.issued.formatted(date: .abbreviated, time: .shortened)). Rain animation follows the forecast volume; it does not show precise rain timing or wind direction.").font(AppType.body(11))
            }
        }.padding(16).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(AppPalette.ink)
    }
}

final class FloodVehicleNode: SCNNode {
    var baseLift: Float = 0
}

struct FloodWorldView: UIViewRepresentable {
    let depth: Double
    let vehicleMode: Bool
    let playing: Bool
    let cameraPreset: Int
    let showScale: Bool
    var forecastRainMM: Double? = nil
    func makeCoordinator() -> Coordinator { Coordinator(vehicleMode: vehicleMode) }
    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        let world = context.coordinator
        view.scene = world.scene
        view.pointOfView = world.camera
        view.allowsCameraControl = true
        view.defaultCameraController.target = SCNVector3(0, 1, 0)
        view.defaultCameraController.minimumVerticalAngle = 8
        view.defaultCameraController.maximumVerticalAngle = 82
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.preferredFramesPerSecond = 30
        view.isPlaying = true
        world.update(depth: depth, playing: playing, preset: cameraPreset, scale: showScale)
        world.updateWeather(rain6hMM: forecastRainMM)
        return view
    }
    func updateUIView(_ view: SCNView, context: Context) {
        let world = context.coordinator
        let changedCamera = world.preset != cameraPreset
        world.update(depth: depth, playing: playing, preset: cameraPreset, scale: showScale)
        world.updateWeather(rain6hMM: forecastRainMM)
        if changedCamera { view.pointOfView = world.camera }
        view.isPlaying = playing
    }
    static func dismantleUIView(_ view: SCNView, coordinator: Coordinator) {
        view.isPlaying = false; view.scene = nil
    }

    final class Coordinator {
        let scene = SCNScene()
        let camera = SCNNode()
        let water = SCNNode()
        let scaleRoot = SCNNode()
        let moving = SCNNode()
        let forecastRain = SCNParticleSystem()
        let weatherNode = SCNNode()
        var weatherBuilt = false
        let vehicleMode: Bool
        var preset = -1
        var lastDepth: Double = -1
        var vehicles: [SCNNode] = []
        init(vehicleMode: Bool) {
            self.vehicleMode = vehicleMode
            build()
        }
        func updateWeather(rain6hMM: Double?) {
            if !weatherBuilt {
                forecastRain.emitterShape = SCNBox(width: 32, height: 0.1, length: 42, chamferRadius: 0)
                forecastRain.particleLifeSpan = 2
                forecastRain.particleSize = 0.035
                forecastRain.particleColor = UIColor(white: 0.85, alpha: 0.6)
                forecastRain.particleVelocity = 9
                forecastRain.spreadingAngle = 4
                forecastRain.emittingDirection = SCNVector3(0, -1, 0)
                forecastRain.isAffectedByGravity = false
                weatherNode.position = SCNVector3(0, 13, -3)
                weatherNode.addParticleSystem(forecastRain); scene.rootNode.addChildNode(weatherNode)
                weatherBuilt = true
            }
            forecastRain.birthRate = rain6hMM.map { CGFloat(min(350, max(0, $0 / 6) * 55)) } ?? 0
        }
        func material(_ color: UIColor, metal: CGFloat = 0, rough: CGFloat = 0.7) -> SCNMaterial {
            let m = SCNMaterial(); m.lightingModel = .physicallyBased
            m.diffuse.contents = color; m.metalness.contents = metal; m.roughness.contents = rough
            return m
        }
        @discardableResult func box(_ parent: SCNNode, _ size: (CGFloat, CGFloat, CGFloat), _ position: (Float, Float, Float), _ color: UIColor, bevel: CGFloat = 0.02, metal: CGFloat = 0) -> SCNNode {
            let g = SCNBox(width: size.0, height: size.1, length: size.2, chamferRadius: bevel)
            g.materials = [material(color, metal: metal)]
            let n = SCNNode(geometry: g); n.position = SCNVector3(position.0, position.1, position.2)
            parent.addChildNode(n); return n
        }
        func build() {
            scene.background.contents = UIColor(red: 0.64, green: 0.72, blue: 0.76, alpha: 1)
            scene.fogColor = UIColor(red: 0.64, green: 0.72, blue: 0.76, alpha: 1)
            scene.fogStartDistance = 38; scene.fogEndDistance = 85
            let sky = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 256)).image { ctx in
                let colors = [UIColor(red: 0.46, green: 0.59, blue: 0.68, alpha: 1).cgColor, UIColor(red: 0.88, green: 0.88, blue: 0.80, alpha: 1).cgColor, UIColor(red: 0.27, green: 0.30, blue: 0.26, alpha: 1).cgColor] as CFArray
                if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.52, 1]) {
                    ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: 256), options: [])
                }
            }
            scene.lightingEnvironment.contents = sky
            scene.lightingEnvironment.intensity = 0.8
            camera.name = "labCamera"; camera.camera = SCNCamera()
            camera.camera?.fieldOfView = 43; camera.camera?.zFar = 160
            camera.camera?.wantsHDR = true; camera.camera?.exposureOffset = 0.2
            scene.rootNode.addChildNode(camera)
            let sun = SCNNode(); sun.light = SCNLight(); sun.light?.type = .directional
            sun.light?.intensity = 1600; sun.light?.temperature = 6200
            sun.light?.castsShadow = true; sun.light?.shadowMode = .deferred
            sun.light?.shadowSampleCount = 16; sun.light?.shadowRadius = 4
            sun.light?.shadowColor = UIColor.black.withAlphaComponent(0.28)
            sun.eulerAngles = SCNVector3(-0.8, -0.6, 0); scene.rootNode.addChildNode(sun)
            let fill = SCNNode(); fill.light = SCNLight(); fill.light?.type = .ambient
            fill.light?.intensity = 450; fill.light?.color = UIColor(red: 0.72, green: 0.81, blue: 0.9, alpha: 1)
            scene.rootNode.addChildNode(fill)
            let root = scene.rootNode
            box(root, (70, 0.3, 80), (0, -0.2, 0), UIColor(red: 0.28, green: 0.34, blue: 0.25, alpha: 1))
            let road = box(root, (vehicleMode ? 17 : 7.5, 0.08, 75), (0, -0.04, 0), UIColor(white: 0.18, alpha: 1))
            road.geometry?.firstMaterial?.roughness.contents = 0.95
            // Deterministic asphalt aggregate; no external texture downloads.
            let texture = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256)).image { ctx in
                UIColor(white: 0.19, alpha: 1).setFill(); ctx.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
                for i in 0..<2200 {
                    UIColor(white: CGFloat(35 + (i * 17 % 35)) / 255, alpha: 1).setFill()
                    ctx.fill(CGRect(x: (i * 73) % 256, y: (i * 109) % 256, width: 1, height: 1))
                }
            }
            road.geometry?.firstMaterial?.diffuse.contents = texture
            road.geometry?.firstMaterial?.diffuse.wrapS = .repeat
            road.geometry?.firstMaterial?.diffuse.wrapT = .repeat
            road.geometry?.firstMaterial?.diffuse.contentsTransform = SCNMatrix4MakeScale(4, 16, 1)
            for z in stride(from: -34, through: 34, by: 5) {
                box(root, (0.10, 0.012, 2.4), (0, 0.006, Float(z)), UIColor(red: 0.85, green: 0.76, blue: 0.46, alpha: 1), bevel: 0)
            }
            let edge: Float = vehicleMode ? 9 : 4.5
            for side: Float in [-1, 1] {
                box(root, (1.4, 0.16, 72), (side * edge, 0.04, 0), UIColor(white: 0.63, alpha: 1))
                for z in stride(from: -34, through: 34, by: 2) {
                    box(root, (1.4, 0.006, 0.025), (side * edge, 0.124, Float(z)), UIColor(white: 0.43, alpha: 1), bevel: 0)
                }
                for z in [-18, -4, 10, 24] {
                    house(x: side * (edge + 5.8), z: Float(z), side: side, variant: abs(z) % 3)
                    tree(x: side * (edge + 2.5), z: Float(z + 5))
                }
            }
            if vehicleMode {
                for i in 0..<3 {
                    let n = car(kind: i)
                    let motion = SCNAction.customAction(duration: 6) { node, elapsed in
                        let lift = (node as? FloodVehicleNode)?.baseLift ?? 0
                        let phase = Float(elapsed) * .pi / 3
                        node.position.y = lift + (lift > 0.01 ? sin(phase) * 0.025 : 0)
                        node.eulerAngles.z = lift > 0.01 ? sin(phase + 0.7) * 0.025 : 0
                        node.eulerAngles.x = lift > 0.01 ? cos(phase) * 0.014 : 0
                    }
                    n.runAction(.repeatForever(motion))
                    n.position = SCNVector3(Float(i - 1) * 4.6, 0, 0)
                    n.name = "vehicle\(i)"; vehicles.append(n); moving.addChildNode(n)
                    label(["SEDAN", "SUV", "PICKUP"][i], at: SCNVector3(Float(i - 1) * 4.6 - 0.8, 0.03, 4.7), parent: scaleRoot, flat: true)
                }
            } else {
                for (i, z) in [-9, 5, 19].enumerated() {
                    let n = car(kind: i); n.position = SCNVector3(i == 1 ? -2.3 : 2.3, 0, Float(z))
                    root.addChildNode(n)
                }
            }
            if !vehicleMode { jacksonvilleLandmarks(root) }
            root.addChildNode(moving)
            buildWater(); root.addChildNode(water); root.addChildNode(scaleRoot)
            // A fixed, legible survey staff makes water depth readable in the scene.
            let staffX: Float = vehicleMode ? 6.2 : 3.5
            let staffHeight: CGFloat = vehicleMode ? 2.65 : 6.3
            box(scaleRoot, (0.18, staffHeight, 0.18), (staffX, Float(staffHeight / 2), 3.4), .white)
            for i in 0...(vehicleMode ? 8 : 20) {
                let y = Float(i) * 0.3048
                box(scaleRoot, (i % 2 == 0 ? 0.34 : 0.24, 0.025, 0.20), (staffX, y, 3.4), i % 2 == 0 ? .black : .systemRed, bevel: 0)
                if i % 2 == 0 { label("\(i) ft", at: SCNVector3(staffX + 0.28, y, 3.4), parent: scaleRoot) }
            }
            for i in 0..<16 {
                let debris = box(water, (0.09, 0.04, CGFloat(0.35 + Double(i % 4) * 0.15)), (Float((i * 7) % 16) - 8, 0.03, Float((i * 11) % 35) - 18), UIColor(red: 0.27, green: 0.22, blue: 0.15, alpha: 1))
                debris.eulerAngles.y = Float(i) * 0.7
                let bob = SCNAction.sequence([.moveBy(x: 0.05, y: 0.025, z: 0.25, duration: 2.4), .moveBy(x: -0.05, y: -0.025, z: -0.25, duration: 2.4)])
                debris.runAction(.repeatForever(bob))
            }
        }
        func jacksonvilleLandmarks(_ root: SCNNode) {
            // A blue lift-bridge silhouette and palms reference the First Coast without pretending to survey a real site.
            let blue = UIColor(red: 0.25, green: 0.46, blue: 0.56, alpha: 1)
            for side: Float in [-1, 1] {
                box(root, (0.35, 7, 0.35), (side * 4.6, 3.5, -27), blue)
                box(root, (0.35, 7, 0.35), (side * 4.6, 3.5, -29), blue)
                for h: Float in [2, 4, 6] { box(root, (0.30, 0.18, 2.3), (side * 4.6, h, -28), blue) }
            }
            box(root, (9.5, 0.28, 2.5), (0, 7, -28), blue)
            for x: Float in [-3, -1, 1, 3] {
                let diagonal = box(root, (2.4, 0.12, 0.12), (x, 6.3, -26.9), blue)
                diagonal.eulerAngles.z = x < 0 ? 0.5 : -0.5
            }
            for (x, z): (Float, Float) in [(-7, 16), (7, -16), (-7, -23)] {
                let trunk = SCNCylinder(radius: 0.14, height: 4.8)
                trunk.materials = [material(UIColor(red: 0.43, green: 0.36, blue: 0.25, alpha: 1))]
                let stem = SCNNode(geometry: trunk); stem.position = SCNVector3(x, 2.4, z); root.addChildNode(stem)
                for i in 0..<7 {
                    let frond = SCNBox(width: 0.24, height: 0.035, length: 2.5, chamferRadius: 0.08)
                    frond.materials = [material(UIColor(red: 0.23, green: 0.40, blue: 0.21, alpha: 1))]
                    let leaf = SCNNode(geometry: frond)
                    let angle = Float(i) * .pi * 2 / 7
                    leaf.position = SCNVector3(x + sin(angle) * 0.85, 4.6, z + cos(angle) * 0.85)
                    leaf.eulerAngles = SCNVector3(0.22, angle, 0); root.addChildNode(leaf)
                }
            }
        }

        func label(_ text: String, at position: SCNVector3, parent: SCNNode, flat: Bool = false) {
            let g = SCNText(string: text, extrusionDepth: 0.001)
            g.font = .monospacedSystemFont(ofSize: 1, weight: .semibold); g.flatness = 0.2
            let m = SCNMaterial(); m.diffuse.contents = UIColor(white: flat ? 0.85 : 0.12, alpha: 1); m.lightingModel = .constant
            g.materials = [m]
            let n = SCNNode(geometry: g); n.scale = SCNVector3(0.28, 0.28, 0.28); n.position = position
            if flat { n.eulerAngles.x = -.pi / 2 } else { n.constraints = [SCNBillboardConstraint()] }
            parent.addChildNode(n)
        }
        func mesh(_ points: [SCNVector3], indices: [Int32]) -> SCNGeometry {
            var vertices: [SCNVector3] = []
            var normals: [SCNVector3] = []
            for i in stride(from: 0, to: indices.count, by: 3) {
                let a = points[Int(indices[i])], b = points[Int(indices[i + 1])], c = points[Int(indices[i + 2])]
                let ab = SIMD3<Float>(b.x - a.x, b.y - a.y, b.z - a.z)
                let ac = SIMD3<Float>(c.x - a.x, c.y - a.y, c.z - a.z)
                let normal = simd_normalize(simd_cross(ab, ac))
                vertices += [a, b, c]
                normals += Array(repeating: SCNVector3(normal.x, normal.y, normal.z), count: 3)
            }
            return SCNGeometry(sources: [SCNGeometrySource(vertices: vertices), SCNGeometrySource(normals: normals)], elements: [SCNGeometryElement(indices: (0..<vertices.count).map { Int32($0) }, primitiveType: .triangles)])
        }
        func house(x: Float, z: Float, side: Float, variant: Int) {
            let n = SCNNode(); n.position = SCNVector3(x, 0.16, z)
            n.eulerAngles.y = side > 0 ? -.pi / 2 : .pi / 2
            let wall = [UIColor(red: 0.71, green: 0.70, blue: 0.61, alpha: 1), UIColor(red: 0.49, green: 0.57, blue: 0.58, alpha: 1), UIColor(red: 0.66, green: 0.51, blue: 0.41, alpha: 1)][variant]
            box(n, (6.5, 0.38, 7.5), (0, 0.19, 0), UIColor(white: 0.43, alpha: 1))
            box(n, (6.2, 3.1, 7.2), (0, 1.93, 0), wall)
            for y in stride(from: 0.55, through: 3.4, by: 0.18) {
                box(n, (6.24, 0.015, 7.24), (0, Float(y), 0), wall.withAlphaComponent(0.85), bevel: 0)
            }
            // Two sloping roof planes with a ridge, overhang and fascia.
            for side: Float in [-1, 1] {
                let roof = box(n, (3.7, 0.18, 7.8), (side * 1.57, 4.1, 0), UIColor(white: 0.22, alpha: 1))
                roof.eulerAngles.z = -side * 0.45
                box(n, (0.12, 0.2, 7.75), (side * 3.3, 3.42, 0), UIColor(white: 0.82, alpha: 1))
                for z1: Float in [-2.1, 1.7] {
                    box(n, (0.06, 1.25, 1.05), (side * 3.14, 2.1, z1), UIColor(white: 0.88, alpha: 1))
                    box(n, (0.07, 1.04, 0.86), (side * 3.18, 2.1, z1), UIColor(red: 0.16, green: 0.25, blue: 0.28, alpha: 1))
                }
            }
            for end: Float in [-1, 1] {
                let points = [SCNVector3(-3.1, 3.48, end * 3.6), SCNVector3(3.1, 3.48, end * 3.6), SCNVector3(0, 4.98, end * 3.6)]
                let g = mesh(points, indices: end > 0 ? [0, 1, 2] : [2, 1, 0]); g.materials = [material(wall)]
                g.firstMaterial?.isDoubleSided = true; n.addChildNode(SCNNode(geometry: g))
            }
            box(n, (0.14, 0.14, 7.8), (0, 4.92, 0), UIColor(white: 0.25, alpha: 1))
            box(n, (0.7, 1.25, 0.8), (1.6, 4.8, -1.4), UIColor(red: 0.39, green: 0.30, blue: 0.26, alpha: 1))
            for wx: Float in [-1.9, 1.9] {
                box(n, (1.2, 1.35, 0.12), (wx, 2.12, 3.65), .init(white: 0.88, alpha: 1))
                box(n, (1.02, 1.17, 0.14), (wx, 2.12, 3.68), UIColor(red: 0.17, green: 0.26, blue: 0.29, alpha: 1), metal: 0.2)
                box(n, (0.045, 1.18, 0.16), (wx, 2.12, 3.7), .white)
                box(n, (1.04, 0.045, 0.16), (wx, 2.12, 3.7), .white)
            }
            box(n, (1.0, 2.1, 0.14), (0, 1.43, 3.68), UIColor(red: 0.22, green: 0.29, blue: 0.28, alpha: 1))
            box(n, (2.1, 0.18, 1.5), (0, 0.26, 4.2), UIColor(white: 0.62, alpha: 1))
            box(n, (1.5, 0.12, 2), (0, 0.1, 5.5), UIColor(white: 0.58, alpha: 1))
            scene.rootNode.addChildNode(n)
        }
        func tree(x: Float, z: Float) {
            let n = SCNNode(); n.position = SCNVector3(x, 0, z)
            let trunk = SCNCylinder(radius: 0.16, height: 3.8); trunk.materials = [material(UIColor(red: 0.28, green: 0.23, blue: 0.17, alpha: 1))]
            let t = SCNNode(geometry: trunk); t.position.y = 1.9; n.addChildNode(t)
            for i in 0..<27 {
                let g = SCNSphere(radius: CGFloat(0.33 + Double(i % 5) * 0.10)); g.segmentCount = 9
                g.materials = [material(UIColor(red: 0.21 + CGFloat(i % 3) * 0.025, green: 0.30 + CGFloat(i % 3) * 0.025, blue: 0.18, alpha: 1))]
                let leaf = SCNNode(geometry: g); leaf.position = SCNVector3(sin(Float(i) * 2.4) * (0.6 + Float(i % 3) * 0.23), 3.1 + Float(i % 7) * 0.30, cos(Float(i) * 2.4) * 1.0)
                n.addChildNode(leaf)
            }
            scene.rootNode.addChildNode(n)
        }
        func car(kind: Int) -> SCNNode {
            let n = FloodVehicleNode()
            let color: UIColor = [UIColor(red: 0.58, green: 0.17, blue: 0.12, alpha: 1), UIColor(red: 0.26, green: 0.34, blue: 0.34, alpha: 1), UIColor(red: 0.68, green: 0.66, blue: 0.59, alpha: 1)][kind]
            let lift: Float = kind == 0 ? 0 : 0.18
            let length: CGFloat = kind == 2 ? 5.3 : 4.6
            // Sculpt the side profile around the wheel wells instead of burying wheels in a box.
            let profile = UIBezierPath()
            let half = length / 2
            let bottom = CGFloat(0.43 + lift)
            profile.move(to: CGPoint(x: -half, y: bottom))
            profile.addLine(to: CGPoint(x: -half, y: CGFloat(0.70 + lift)))
            profile.addQuadCurve(to: CGPoint(x: -half + 0.27, y: CGFloat(0.87 + lift)), controlPoint: CGPoint(x: -half, y: CGFloat(0.88 + lift)))
            profile.addLine(to: CGPoint(x: -1.15, y: CGFloat(0.94 + lift)))
            profile.addLine(to: CGPoint(x: half - 0.25, y: CGFloat(0.91 + lift)))
            profile.addQuadCurve(to: CGPoint(x: half, y: CGFloat(0.76 + lift)), controlPoint: CGPoint(x: half, y: CGFloat(0.91 + lift)))
            profile.addLine(to: CGPoint(x: half, y: bottom))
            let arch: CGFloat = kind == 0 ? 0.41 : 0.47
            for center: CGFloat in [1.48, -1.48] {
                profile.addLine(to: CGPoint(x: center + arch, y: bottom))
                profile.addCurve(to: CGPoint(x: center - arch, y: bottom), controlPoint1: CGPoint(x: center + arch, y: bottom + arch * 1.10), controlPoint2: CGPoint(x: center - arch, y: bottom + arch * 1.10))
            }
            profile.close()
            let shell = SCNShape(path: profile, extrusionDepth: 1.82)
            shell.chamferRadius = 0.055
            shell.materials = [material(color, metal: 0.55, rough: 0.24)]
            let body = SCNNode(geometry: shell); body.eulerAngles.y = .pi / 2
            n.addChildNode(body)
            box(n, (1.64, 0.13, length - 0.1), (0, 0.38 + lift, 0), UIColor(white: 0.12, alpha: 1), bevel: 0.05)
            // Tapered cabin silhouette with dark glazing and painted roof/pillars.
            let cabinBottom: Float = 0.90 + lift
            let cabinTop: Float = kind == 0 ? 1.48 : 1.77
            let front: Float = kind == 2 ? -1.65 : -1.30
            let rear: Float = kind == 2 ? 0.35 : 1.35
            let vertices = [
                SCNVector3(-0.82, cabinBottom, front), SCNVector3(0.82, cabinBottom, front),
                SCNVector3(0.82, cabinBottom, rear), SCNVector3(-0.82, cabinBottom, rear),
                SCNVector3(-0.68, cabinTop, front + 0.45), SCNVector3(0.68, cabinTop, front + 0.45),
                SCNVector3(0.68, cabinTop, rear - 0.35), SCNVector3(-0.68, cabinTop, rear - 0.35)]
            let faces: [Int32] = [0,4,5, 0,5,1, 1,5,6, 1,6,2, 2,6,7, 2,7,3, 3,7,4, 3,4,0, 4,7,6, 4,6,5]
            let cabinGeometry = mesh(vertices, indices: faces)
            cabinGeometry.materials = [material(UIColor(red: 0.10, green: 0.17, blue: 0.20, alpha: 1), metal: 0.35, rough: 0.12)]
            cabinGeometry.firstMaterial?.isDoubleSided = true
            let cabin = SCNNode(geometry: cabinGeometry); n.addChildNode(cabin)
            cabin.geometry?.firstMaterial?.roughness.contents = 0.12
            func trim(_ a: SCNVector3, _ b: SCNVector3, radius: CGFloat, color: UIColor) {
                let dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z
                let distance = sqrt(dx * dx + dy * dy + dz * dz)
                let geometry = SCNCylinder(radius: radius, height: CGFloat(distance))
                geometry.radialSegmentCount = 8
                geometry.materials = [material(color, metal: 0.5, rough: 0.30)]
                let bar = SCNNode(geometry: geometry)
                bar.position = SCNVector3((a.x + b.x)/2, (a.y + b.y)/2, (a.z + b.z)/2)
                bar.look(at: b, up: SCNVector3(0, 0, 1), localFront: SCNVector3(0, 1, 0))
                n.addChildNode(bar)
            }
            for edge in [(0,4),(1,5),(2,6),(3,7),(4,5),(6,7),(0,1),(2,3)] {
                trim(vertices[edge.0], vertices[edge.1], radius: 0.035, color: color)
            }
            let top: Float = cabinTop + 0.03
            box(n, (1.40, 0.08, CGFloat(rear - front - 0.8)), (0, top, (front + rear + 0.10) / 2), color, bevel: 0.06, metal: 0.45)
            for side: Float in [-1, 1] {
                box(n, (0.06, 0.64, 0.10), (side * 0.80, 1.22 + lift, 0.1), color, bevel: 0.02)
                box(n, (0.19, 0.14, 0.30), (side * 0.99, 1.05 + lift, -0.85), color, bevel: 0.06)
                for z: Float in [-0.5, 0.65] {
                    box(n, (0.025, 0.04, 0.20), (side * 0.94, 0.84 + lift, z), UIColor(white: 0.65, alpha: 1), metal: 0.8)
                }
                for z: Float in [-1.48, 1.48] {
                    let tire = SCNCylinder(radius: kind == 0 ? 0.34 : 0.4, height: 0.25); tire.radialSegmentCount = 32
                    tire.materials = [material(UIColor(white: 0.055, alpha: 1), rough: 0.95)]
                    let wheel = SCNNode(geometry: tire); wheel.eulerAngles.z = .pi / 2
                    wheel.position = SCNVector3(side * 0.92, kind == 0 ? 0.34 : 0.4, z)
                    n.addChildNode(wheel)
                    let rim = SCNCylinder(radius: 0.22, height: 0.265); rim.materials = [material(UIColor(white: 0.65, alpha: 1), metal: 0.85, rough: 0.25)]
                    let r = SCNNode(geometry: rim); r.position = wheel.position; r.eulerAngles.z = .pi / 2; n.addChildNode(r)
                    for spoke in 0..<5 {
                        let s = box(n, (0.02, 0.035, 0.32), (side * 1.06, wheel.position.y, z), UIColor(white: 0.15, alpha: 1), bevel: 0.01)
                        s.eulerAngles.x = Float(spoke) * .pi / 5
                    }
                }
            }
            for end: Float in [-1, 1] {
                box(n, (1.65, 0.13, 0.13), (0, 0.46 + lift, end * (Float(length) / 2 - 0.03)), UIColor(white: 0.27, alpha: 1), bevel: 0.04, metal: 0.5)
                box(n, (0.38, 0.13, 0.035), (0, 0.68 + lift, end * (Float(length) / 2 + 0.03)), UIColor(white: 0.82, alpha: 1), bevel: 0.01)
            }
            if kind == 1 {
                for side: Float in [-1, 1] { box(n, (0.045, 0.07, 1.8), (side * 0.57, top + 0.10, 0), UIColor(white: 0.12, alpha: 1), bevel: 0.02) }
            }
            if kind == 2 {
                box(n, (1.5, 0.12, 1.9), (0, 0.94, 1.35), UIColor(white: 0.12, alpha: 1))
                for side: Float in [-1, 1] { box(n, (0.15, 0.28, 2.0), (side * 0.85, 1.04, 1.35), color, metal: 0.4) }
            }
            for side: Float in [-1, 1] {
                let front = box(n, (0.46, 0.16, 0.08), (side * 0.57, 0.76 + lift, -Float(length)/2), UIColor(red: 0.94, green: 0.94, blue: 0.79, alpha: 1), bevel: 0.04)
                front.geometry?.firstMaterial?.emission.contents = UIColor(white: 0.25, alpha: 1)
                box(n, (0.34, 0.19, 0.08), (side * 0.64, 0.75 + lift, Float(length)/2), UIColor(red: 0.55, green: 0.035, blue: 0.025, alpha: 1), bevel: 0.04)
            }
            box(n, (0.7, 0.20, 0.06), (0, 0.60 + lift, -Float(length)/2 - 0.02), UIColor(white: 0.08, alpha: 1))
            return n
        }
        func buildWater() {
            let g = SCNPlane(width: 65, height: 75); g.widthSegmentCount = 100; g.heightSegmentCount = 100
            let m = material(UIColor(red: 0.25, green: 0.34, blue: 0.24, alpha: 1), metal: 0.28, rough: 0.22)
            m.isDoubleSided = true; m.transparency = 1.0
            m.shaderModifiers = [.geometry: """
            #pragma body
            float t = u_time;
            float x = _geometry.position.x;
            float y = _geometry.position.y;
            _geometry.position.z += 0.018 * sin(x * 3.2 + y * 1.8 + t * 1.5) + 0.011 * sin(y * 6.0 - x * 1.2 + t * 2.1);
            _geometry.normal = normalize(float3(-0.0576 * cos(x * 3.2 + y * 1.8 + t * 1.5) + 0.0132 * cos(y * 6.0 - x * 1.2 + t * 2.1), -0.0324 * cos(x * 3.2 + y * 1.8 + t * 1.5) - 0.066 * cos(y * 6.0 - x * 1.2 + t * 2.1), 1.0));
            """]
            g.materials = [m]
            let surface = SCNNode(geometry: g); surface.eulerAngles.x = -.pi / 2
            surface.renderingOrder = 10; water.addChildNode(surface)
        }
        func update(depth: Double, playing: Bool, preset: Int, scale: Bool) {
            let metres = Float(max(0, depth)) * 0.3048
            if lastDepth != depth {
                SCNTransaction.begin(); SCNTransaction.animationDuration = 0.25
                water.position.y = metres; water.isHidden = depth < 0.03
                // Bounded illustration of loss of ground contact, not a clearance threshold.
                for (i, car) in vehicles.enumerated() {
                    let lift = max(0, metres - (i == 0 ? 0.72 : 0.96)) * 0.65
                    (car as? FloodVehicleNode)?.baseLift = lift
                    car.position.y = lift
                    car.eulerAngles.z = lift > 0 ? 0.045 : 0
                }
                SCNTransaction.commit(); lastDepth = depth
            }
            water.isPaused = !playing; moving.isPaused = !playing
            scaleRoot.isHidden = !scale
            if self.preset != preset {
                self.preset = preset
                let positions: [SCNVector3] = vehicleMode ? [SCNVector3(14, 10, 19), SCNVector3(11, 3.4, 10), SCNVector3(0, 24, 12)] : [SCNVector3(19, 15, 25), SCNVector3(3, 2.1, 18), SCNVector3(0, 34, 15)]
                camera.eulerAngles = SCNVector3Zero
                camera.position = positions[preset % 3]; camera.look(at: SCNVector3(0, vehicleMode ? 0.8 : 1.5, 0))
            }
        }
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
                            .font(.system(.largeTitle, design: .default))
                            .fontWeight(.bold)
                        
                        Text("Estimated impact at \(floodHeight, specifier: "%.1f") feet")
                            .font(.system(.subheadline, design: .default))
                            .foregroundColor(AppPalette.ink)
                    }
                    .padding(.top)
                    
                    // Risk Level
                    HStack {
                        Text("Risk Level:")
                            .font(.system(.headline, design: .default))
                        Spacer()
                        Text(riskLevel)
                            .font(.system(.headline, design: .default))
                            .foregroundColor(riskColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(riskColor.opacity(0.2))
                            .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                    }
                    .padding()
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                    
                    // Damage Categories
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Potential Damage")
                            .font(.system(.title2, design: .default))
                            .fontWeight(.semibold)
                        
                        ForEach(damageCategories, id: \.category) { damage in
                            DamageCategoryRow(damage: damage)
                        }
                    }
                    .padding()
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                    
                    // Recommendations
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Immediate Actions")
                            .font(.system(.title2, design: .default))
                            .fontWeight(.semibold)
                        
                        ForEach(recommendations, id: \.self) { recommendation in
                            HStack(alignment: .top) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(AppPalette.ink)
                                    .padding(.top, 2)
                                Text(recommendation)
                                    .font(.system(.subheadline, design: .default))
                                Spacer()
                            }
                        }
                    }
                    .padding()
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                    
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
                    .font(.system(.headline, design: .default))
                Spacer()
                Text(damage.severity)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(severityColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(severityColor.opacity(0.2))
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }
            Text(damage.description)
                .font(.system(.subheadline, design: .default))
                .foregroundColor(AppPalette.ink)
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
                        .font(.system(.largeTitle, design: .default))
                        .fontWeight(.bold)
                        .padding(.top)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Current Simulation")
                            .font(.system(.title2, design: .default))
                            .fontWeight(.semibold)
                        
                        Text("Flood Height: \(floodHeight, specifier: "%.1f") feet")
                            .font(.system(.headline, design: .default))
                        
                        Text("This simulation shows the potential impact of flood waters at the specified height. The blue plane represents the water level, while the reference objects help you understand the scale of the flooding.")
                            .font(.system(.body, design: .default))
                    }
                    .padding()
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("How to Use")
                            .font(.system(.title2, design: .default))
                            .fontWeight(.semibold)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("• Pinch to zoom in/out")
                            Text("• Drag to rotate the view")
                            Text("• Use two fingers to pan around")
                            Text("• Tap the play button to see flood animation")
                        }
                        .font(.system(.body, design: .default))
                    }
                    .padding()
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                    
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

