import SwiftUI
import ARKit
import SceneKit
import AVFoundation

struct FloodWaterlineARView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var depth = 2.0
    @State private var running = false
    @State private var status = "Find a clear, textured floor."
    @State private var reset = 0
    @State private var cameraDenied = false
    private var supported: Bool {
        #if targetEnvironment(simulator)
        false
        #else
        ARWorldTrackingConfiguration.isSupported
        #endif
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("JACKSONVILLE / WATERLINE VIEW").font(AppType.label(9)).tracking(1.2).foregroundStyle(AppPalette.accent)
                            Text("See what rising\nwater looks like.").font(AppType.heading(27))
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        JacksonvilleRiverDrawing().frame(width: 90, height: 100)
                    }
                    if supported && running {
                        ZStack(alignment: .top) {
                            WaterlineARScene(depth: depth, reset: reset, status: $status)
                            VStack {
                                Label("CAMERA AR · LIFE SIZE", systemImage: "arkit").font(AppType.label(10)).padding(10)
                                    .background(AppPalette.paper, in: Capsule())
                                Spacer()
                                Image(systemName: "plus.viewfinder").font(.system(size: 38, weight: .ultraLight)).foregroundStyle(.white)
                                Spacer()
                                Text(status).font(AppType.label(12)).padding(12).background(AppPalette.paper, in: RoundedRectangle(cornerRadius: 10))
                            }.padding(14).allowsHitTesting(false)
                        }.frame(height: 380).clipShape(RoundedRectangle(cornerRadius: 16))
                        HStack {
                            Button { reset += 1 } label: { Label("Place again", systemImage: "arrow.counterclockwise") }
                            Spacer()
                            Button("Stop camera") { running = false }
                        }.font(AppType.label(13)).frame(minHeight: 44)
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            ZStack(alignment: .topLeading) {
                                FloodWorldView(depth: depth, vehicleMode: false, playing: true, cameraPreset: 1, showScale: true)
                                Text("INTERACTIVE PREVIEW · NO CAMERA").font(AppType.label(9)).padding(9).background(AppPalette.paper, in: Capsule()).padding(12)
                            }.frame(height: 285).clipShape(RoundedRectangle(cornerRadius: 14))
                            if supported {
                                Text("Tap Start AR, move your phone slowly, then tap a detected floor. The waterline stays in place as you move around it.")
                                    .font(AppType.body(13))
                                Button(action: startCamera) {
                                    Label("Start camera AR", systemImage: "arkit").font(AppType.label(15)).frame(maxWidth: .infinity).padding(16)
                                        .foregroundStyle(AppPalette.paper).background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 12))
                                }.buttonStyle(.plain)
                                if cameraDenied { Text("Camera access is off. Enable it in iPhone Settings to use AR.").font(AppType.body(12)) }
                            } else {
                                Label("Camera AR needs a supported physical iPhone.", systemImage: "iphone").font(AppType.label(13))
                                Text("This simulator shows the interactive depth study. Floor detection and camera placement run only on a real device.").font(AppType.body(12))
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Choose a water depth").font(AppType.label(14))
                            Spacer()
                            Text("\(depth, specifier: "%.1f") ft").font(AppType.heading(24)).monospacedDigit()
                        }
                        Slider(value: $depth, in: 0...6, step: 0.1).accessibilityLabel("Illustrative water depth in feet")
                        HStack {
                            ForEach([0.0, 0.5, 1, 2, 4, 6], id: \.self) { value in
                                Button("\(value, specifier: "%g")") { depth = value }
                                    .font(AppType.label(12)).frame(maxWidth: .infinity, minHeight: 44)
                                    .background(depth == value ? AppPalette.accentSurface : AppPalette.surface, in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 9) {
                        Label("A scale reference, not a predicted flood depth", systemImage: "ruler").font(AppType.label(14))
                        Text("One scene metre equals one real-world metre in camera AR. The floor you select is the zero reference. This visualization is independent of the outlook index and NOAA's tidal datum.")
                            .font(AppType.body(12))
                        Text("Use it indoors in a clear space. Never approach real floodwater to try the app.").font(AppType.body(12))
                    }.padding(16).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 14))
                }.padding(20)
            }.background(AppPalette.paper).foregroundStyle(AppPalette.ink).tint(AppPalette.accent)
                .navigationTitle("AR waterline").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
                .onChange(of: phase) { _, value in if value != .active { running = false } }
                .onDisappear { running = false }
        }
    }
    private func startCamera() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: running = true
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async { cameraDenied = !granted; running = granted }
            }
        default: cameraDenied = true
        }
    }
}

struct WaterlineARScene: UIViewRepresentable {
    let depth: Double
    let reset: Int
    @Binding var status: String
    func makeCoordinator() -> Coordinator { Coordinator(status: $status) }
    func makeUIView(context: Context) -> ARSCNView {
        let view = ARSCNView(frame: .zero)
        view.scene = SCNScene(); view.delegate = context.coordinator
        view.automaticallyUpdatesLighting = true; view.autoenablesDefaultLighting = true
        view.preferredFramesPerSecond = 30; view.antialiasingMode = .multisampling4X
        context.coordinator.view = view
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.place(_:))))
        context.coordinator.start()
        return view
    }
    func updateUIView(_ view: ARSCNView, context: Context) {
        let c = context.coordinator
        c.depth = depth
        if c.reset != reset { c.reset = reset; c.start() }
        c.updateDepth()
    }
    static func dismantleUIView(_ view: ARSCNView, coordinator: Coordinator) { view.session.pause(); view.delegate = nil; view.scene.rootNode.childNodes.forEach { $0.removeFromParentNode() } }
    final class Coordinator: NSObject, ARSCNViewDelegate {
        weak var view: ARSCNView?
        var status: Binding<String>
        var depth = 2.0
        var reset = 0
        var root: SCNNode?
        var anchor: ARAnchor?
        let water = SCNNode()
        let marker = SCNNode()
        var lastDepth = -1.0
        init(status: Binding<String>) { self.status = status }
        func start() {
            guard let view else { return }
            root?.removeFromParentNode(); root = nil; anchor = nil; lastDepth = -1
            let configuration = ARWorldTrackingConfiguration()
            configuration.planeDetection = [.horizontal]; configuration.environmentTexturing = .automatic
            view.session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
            status.wrappedValue = "Move slowly, then tap a detected floor."
        }
        @objc func place(_ gesture: UITapGestureRecognizer) {
            guard let view else { return }
            let point = gesture.location(in: view)
            let query = view.raycastQuery(from: point, allowing: .existingPlaneGeometry, alignment: .horizontal)
                ?? view.raycastQuery(from: point, allowing: .estimatedPlane, alignment: .horizontal)
            guard let query, let hit = view.session.raycast(query).first else { status.wrappedValue = "Aim at a textured floor and try again."; return }
            if let anchor { view.session.remove(anchor: anchor) }
            root?.removeFromParentNode(); root = nil
            let anchor = ARAnchor(name: "RootsWaterline", transform: hit.worldTransform)
            self.anchor = anchor; view.session.add(anchor: anchor)
        }
        func renderer(_ renderer: SCNSceneRenderer, didAdd node: SCNNode, for anchor: ARAnchor) {
            guard anchor.name == "RootsWaterline" else { return }
            DispatchQueue.main.async { [weak self] in guard let self, self.anchor?.identifier == anchor.identifier else { return }; self.build(on: node) }
        }
        func material(_ color: UIColor) -> SCNMaterial {
            let m = SCNMaterial(); m.diffuse.contents = color; m.lightingModel = .constant; m.isDoubleSided = true
            return m
        }
        func build(on node: SCNNode) {
            root = node
            let plane = SCNPlane(width: 6, height: 6)
            let m = material(UIColor(red: 0.28, green: 0.49, blue: 0.44, alpha: 0.32))
            m.writesToDepthBuffer = false; m.blendMode = .alpha; plane.materials = [m]
            water.geometry = plane; water.eulerAngles.x = -.pi / 2
            node.addChildNode(water)
            let staff = SCNBox(width: 0.045, height: 1.95, length: 0.045, chamferRadius: 0.004)
            staff.materials = [material(UIColor(AppPalette.paper))]
            let ruler = SCNNode(geometry: staff); ruler.position = SCNVector3(0.65, 0.975, 0); node.addChildNode(ruler)
            for i in 0...6 {
                let mark = SCNBox(width: i % 2 == 0 ? 0.12 : 0.08, height: 0.012, length: 0.05, chamferRadius: 0)
                mark.materials = [material(UIColor(AppPalette.ink))]
                let tick = SCNNode(geometry: mark); tick.position = SCNVector3(0.65, Float(i) * 0.3048, 0); node.addChildNode(tick)
                let text = SCNText(string: "\(i) ft", extrusionDepth: 0)
                text.font = .monospacedSystemFont(ofSize: 1, weight: .medium); text.materials = [material(.white)]
                let label = SCNNode(geometry: text); label.scale = SCNVector3(0.055, 0.055, 0.055)
                label.position = SCNVector3(0.74, Float(i) * 0.3048, 0); label.constraints = [SCNBillboardConstraint()]; node.addChildNode(label)
            }
            let ring = SCNTorus(ringRadius: 0.35, pipeRadius: 0.007)
            ring.materials = [material(UIColor(AppPalette.sand))]
            marker.geometry = ring; node.addChildNode(marker)
            lastDepth = -1; updateDepth()
            status.wrappedValue = "Waterline placed · 1:1 scale · tap to move"
        }
        func updateDepth() {
            guard root != nil, lastDepth != depth else { return }
            lastDepth = depth
            SCNTransaction.begin(); SCNTransaction.animationDuration = 0.25
            water.position.y = Float(depth * 0.3048)
            marker.position.y = Float(depth * 0.3048) + 0.008
            water.isHidden = depth == 0
            SCNTransaction.commit()
        }
        func session(_ session: ARSession, didFailWithError error: Error) {
            DispatchQueue.main.async { [weak self] in self?.status.wrappedValue = "Tracking interrupted. Use Place again to restart." }
        }
    }
}
#Preview { FloodWaterlineARView() }
