import SwiftUI
// MARK: - Roots Beacon engineering demonstrator
// All readings below are fixed demo fixtures. No Bluetooth or satellite link is implemented.
import SceneKit
import Charts

struct BeaconReading: Identifiable {
    let id: Int
    let humidity: Double
    let temperature: Double
    let surfaceIndex: Double
    static let replay = [
        BeaconReading(id: 0, humidity: 86, temperature: 27.1, surfaceIndex: 81),
        BeaconReading(id: 1, humidity: 84, temperature: 27.0, surfaceIndex: 78),
        BeaconReading(id: 2, humidity: 82, temperature: 26.8, surfaceIndex: 74),
        BeaconReading(id: 3, humidity: 79, temperature: 26.5, surfaceIndex: 70),
        BeaconReading(id: 4, humidity: 77, temperature: 26.4, surfaceIndex: 67),
        BeaconReading(id: 5, humidity: 75, temperature: 26.2, surfaceIndex: 64)
    ]
}

struct BeaconInspection: Codable, Identifiable {
    var id = UUID()
    let date: Date
    let location: String
    let humidity: Double
    let temperature: Double
    let surfaceIndex: Double
    let sampleCount: Int
    let source: String
    var report: String {
        "ROOTS BEACON / SIMULATED INSPECTION\nRecorded: \(date.ISO8601Format())\nDemo location: \(location)\nSource: \(source)\nSamples replayed: \(sampleCount)\nRelative humidity: \(humidity)%\nTemperature: \(temperature) C\nIllustrative surface index: \(surfaceIndex)/100 (uncalibrated)\nNo physical device connected. These values are synthetic and cannot establish structural, electrical, mold, or re-entry safety."
    }
}

struct BeaconStationView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @AppStorage("rootsBeaconDemoInspections.v1") private var savedData = Data()
    @State private var running = false
    @State private var cursor = -1
    @State private var room = "Living room"
    @State private var inspectionSaved = false
    @State private var inspections: [BeaconInspection] = []
    @State private var scene = BeaconHardwareScene.make()
    @State private var showingJournal = false
    private var current: BeaconReading? { cursor >= 0 ? BeaconReading.replay[cursor] : nil }
    private var samples: [BeaconReading] { cursor >= 0 ? Array(BeaconReading.replay.prefix(cursor + 1)) : [] }
    private var complete: Bool { cursor == BeaconReading.replay.count - 1 }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("RECOVERY / ROOTS BEACON").font(AppType.label(10)).tracking(1.2)
                            Text("Roots Beacon").font(AppType.heading(30))
                            Text("Keep a record of room conditions.").font(AppType.body(14))
                        }
                        Spacer(minLength: 0)
                    }
                    Label("Sample readings · no device connected", systemImage: "waveform.path")
                        .font(AppType.label(12)).foregroundStyle(AppPalette.accent)
                    ZStack(alignment: .bottomLeading) {
                        SceneView(scene: scene, options: [.allowsCameraControl, .autoenablesDefaultLighting])
                        VStack(alignment: .leading, spacing: 5) {
                            Text("RB–01 / STATION DESIGN").font(AppType.label(9))
                            Text("Drag to inspect the assembly").font(AppType.body(11))
                        }.padding(12).background(AppPalette.paper.opacity(0.94), in: RoundedRectangle(cornerRadius: 8)).padding(12).allowsHitTesting(false)
                    }.frame(height: 270).clipShape(RoundedRectangle(cornerRadius: 16))
                        .accessibilityLabel("Interactive concept model: four rails, stacked circuit boards, transparent panels and camera module")
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Circle().fill(running ? AppPalette.green : AppPalette.sand).frame(width: 8, height: 8)
                            Text(running ? "Sample readings playing" : complete ? "Sample complete" : "Ready to view sample readings").font(AppType.label(15))
                            Spacer()
                            Text("\(samples.count)/6 readings").font(AppType.body(11)).monospacedDigit()
                        }
                        Text("View a sample of six sensor readings and save a room record. These readings are simulated; no physical device is connected.").font(AppType.body(12))
                        Button {
                            cursor = -1; inspectionSaved = false; running = true
                        } label: {
                            Label(complete ? "View sample again" : "View sample readings", systemImage: "antenna.radiowaves.left.and.right")
                                .font(AppType.label(14)).frame(maxWidth: .infinity, minHeight: 48)
                                .foregroundStyle(AppPalette.paper).background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain).disabled(running)
                        if running { Button("Pause sample") { running = false }.font(AppType.label(12)).frame(minHeight: 44) }
                    }.padding(16).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                    if let reading = current {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("SAMPLE ROOM READINGS").font(AppType.label(10)).tracking(1.4)
                            HStack(alignment: .top) {
                                sensor("Humidity", value: String(format: "%.0f%%", reading.humidity), icon: "humidity")
                                sensor("Temperature", value: String(format: "%.1f°C", reading.temperature), icon: "thermometer.medium")
                                sensor("Surface index", value: String(format: "%.0f", reading.surfaceIndex), icon: "square.3.layers.3d")
                            }
                            Chart(samples) { point in
                                LineMark(x: .value("Packet", point.id + 1), y: .value("Relative humidity", point.humidity))
                                    .foregroundStyle(AppPalette.accent).lineStyle(StrokeStyle(lineWidth: 3))
                                PointMark(x: .value("Packet", point.id + 1), y: .value("Relative humidity", point.humidity)).foregroundStyle(AppPalette.accent)
                            }.chartXScale(domain: 1...6).chartYScale(domain: 50...100).frame(height: 120)
                                .accessibilityLabel("Sample humidity readings in sequence")
                            Text("These sample readings show how a room record could look. The surface index is a made-up comparison scale, not a measured moisture level. Each point is a sample reading, not an hour of drying.").font(AppType.body(11))
                        }.padding(16).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Keep an inspection record").font(AppType.heading(21))
                            Text("Save the sample under a room name to see how inspection records are organized. Use your recovery journal for observations you enter yourself.").font(AppType.body(13))
                            Picker("Room for this sample", selection: $room) { ForEach(["Living room", "Garage", "Entryway"], id: \.self) { Text($0) } }.pickerStyle(.menu)
                            Button {
                                let record = BeaconInspection(date: Date(), location: room, humidity: reading.humidity, temperature: reading.temperature, surfaceIndex: reading.surfaceIndex, sampleCount: samples.count, source: "Synthetic six-packet replay / RB-01")
                                inspections.insert(record, at: 0)
                                inspections = Array(inspections.prefix(12))
                                savedData = (try? JSONEncoder().encode(inspections)) ?? Data()
                                inspectionSaved = true
                            } label: {
                                Label(inspectionSaved ? "Sample inspection saved" : "Save sample inspection", systemImage: inspectionSaved ? "checkmark.circle.fill" : "square.and.arrow.down")
                                    .font(AppType.label(14)).frame(maxWidth: .infinity, minHeight: 48)
                                    .background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 10))
                            }.disabled(!complete || inspectionSaved)
                            if !complete { Text("Let all six sample readings finish before saving.").font(AppType.body(11)) }
                            Text("Document conditions → compare records → request a qualified inspection. Sensor readings alone cannot establish whether a building is safe to enter or occupy.").font(AppType.body(12))
                        }
                    }
                    if !inspections.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Inspection records").font(AppType.heading(21))
                            ForEach(inspections) { record in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(record.location).font(AppType.label(14))
                                        Text(record.date.formatted(date: .abbreviated, time: .shortened)).font(AppType.body(11))
                                        Text("SIMULATED · \(Int(record.humidity))% RH").font(AppType.label(10)).foregroundStyle(AppPalette.accent)
                                    }
                                    Spacer()
                                    ShareLink(item: record.report) { Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44) }.accessibilityLabel("Export simulated inspection for \(record.location)")
                                }.padding(12).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                    Button { showingJournal = true } label: {
                        Label("Write your own recovery observation", systemImage: "square.and.pencil")
                            .font(AppType.label(14)).frame(maxWidth: .infinity, minHeight: 48)
                            .background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 10))
                    }.buttonStyle(.plain)
                    DisclosureGroup("About Roots Beacon") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Concept architecture: environmental sensors → microcontroller → a future BLE packet service → phone inspection log. The current demo implements only the app and replay transport.")
                            Text("A team member built the reference CubeSat through MIT Beaver Works Summer Institute’s Build a CubeSat Challenge. That learning experience inspired Roots Beacon. This app is our team’s work; BWSI is not a project partner or endorser. The model is illustrative, not dimensionally verified.")
                            Text("To connect hardware: verify the board and sensors, implement a documented BLE service, calibrate readings against references, and validate timestamps, disconnections and battery behavior.")
                        }.font(AppType.body(12)).padding(.top, 10)
                    }.font(AppType.label(14))
                }.padding(20)
            }.background(AppPalette.paper).foregroundStyle(AppPalette.ink)
                .navigationTitle("Roots Beacon").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(AppPalette.accent)
            .sheet(isPresented: $showingJournal) { RecoveryJournalView() }
            .onAppear { inspections = (try? JSONDecoder().decode([BeaconInspection].self, from: savedData)) ?? [] }
            .onChange(of: phase) { _, phase in if phase != .active { running = false } }
            .task(id: running) {
                guard running else { return }
                for next in BeaconReading.replay.indices {
                    do { try await Task.sleep(for: .seconds(1.5)) } catch { return }
                    guard !Task.isCancelled, running else { return }
                    cursor = next
                }
                running = false
            }
    }
    private func sensor(_ title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).foregroundStyle(AppPalette.accent)
            Text(value).font(AppType.heading(23)).minimumScaleFactor(0.7).lineLimit(1).monospacedDigit()
            Text(title).font(AppType.body(10))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum BeaconHardwareScene {
    static func make() -> SCNScene {
        let scene = SCNScene(); scene.background.contents = UIColor(red: 0.90, green: 0.93, blue: 0.86, alpha: 1)
        let assembly = SCNNode(); scene.rootNode.addChildNode(assembly)
        func material(_ color: UIColor, metal: CGFloat = 0) -> SCNMaterial {
            let m = SCNMaterial(); m.diffuse.contents = color; m.metalness.contents = metal; m.roughness.contents = 0.55; return m
        }
        let rail = material(UIColor(red: 0.15, green: 0.38, blue: 0.23, alpha: 1), metal: 0.65)
        let board = material(UIColor(red: 0.16, green: 0.23, blue: 0.19, alpha: 1))
        let silver = material(.lightGray, metal: 0.8), black = material(.black)
        func box(_ w: CGFloat, _ h: CGFloat, _ l: CGFloat, _ p: SCNVector3, _ m: SCNMaterial) {
            let g = SCNBox(width: w, height: h, length: l, chamferRadius: 0.012); g.materials = [m]
            let n = SCNNode(geometry: g); n.position = p; assembly.addChildNode(n)
        }
        for x: Float in [-0.62, 0.62] { for z: Float in [-0.62, 0.62] {
            box(0.09, 1.65, 0.09, SCNVector3(x, 0, z), rail)
            for y: Float in [-0.68, 0, 0.68] {
                let bolt = SCNSphere(radius: 0.028); bolt.materials = [silver]
                let n = SCNNode(geometry: bolt); n.position = SCNVector3(x, y, z + (z > 0 ? 0.05 : -0.05)); assembly.addChildNode(n)
            }
        } }
        let glass = material(UIColor(white: 0.8, alpha: 0.16)); glass.transparency = 0.22; glass.isDoubleSided = true; glass.writesToDepthBuffer = false
        for y: Float in [-0.72, 0.72] { box(1.32, 0.035, 1.32, SCNVector3(0, y, 0), glass) }
        for z: Float in [-0.63, 0.63] { box(1.22, 1.4, 0.012, SCNVector3(0, 0, z), glass) }
        for y: Float in [-0.45, 0.15] {
            box(1.05, 0.035, 0.95, SCNVector3(0, y, 0), board)
            for i in 0..<4 {
                box(0.18, 0.06, 0.18, SCNVector3(Float(i % 2) * 0.40 - 0.20, y + 0.05, Float(i / 2) * 0.40 - 0.20), black)
                box(0.1, 0.075, 0.17, SCNVector3(Float(i) * 0.23 - 0.36, y + 0.06, -0.40), silver)
            }
            for x: Float in [-0.45, 0.45] { for z: Float in [-0.39, 0.39] { box(0.03, 0.58, 0.03, SCNVector3(x, y + 0.27, z), silver) } }
        }
        box(0.74, 0.1, 0.66, SCNVector3(0, 0.58, 0), black)
        box(0.35, 0.28, 0.045, SCNVector3(0, -0.28, 0.50), board)
        let lens = SCNCylinder(radius: 0.12, height: 0.12); lens.materials = [black]
        let camera = SCNNode(geometry: lens); camera.eulerAngles.x = .pi / 2; camera.position = SCNVector3(0, -0.27, 0.58); assembly.addChildNode(camera)
        let optic = SCNSphere(radius: 0.065); optic.materials = [material(UIColor(red: 0.23, green: 0.42, blue: 0.48, alpha: 1), metal: 0.8)]
        let eye = SCNNode(geometry: optic); eye.position = SCNVector3(0, -0.27, 0.65); assembly.addChildNode(eye)
        let cameraNode = SCNNode(); cameraNode.camera = SCNCamera(); cameraNode.camera?.fieldOfView = 35; cameraNode.position = SCNVector3(2.1, 1.5, 2.8); cameraNode.look(at: SCNVector3Zero); scene.rootNode.addChildNode(cameraNode)
        let light = SCNNode(); light.light = SCNLight(); light.light?.type = .omni; light.light?.intensity = 800; light.position = SCNVector3(-2, 4, 4); scene.rootNode.addChildNode(light)
        return scene
    }
}

// MARK: - Synthetic learning-to-rank experiment (not an evacuation model)
struct RouteLabCandidate: Identifiable {
    let id: String
    let minutes: Double
    let miles: Double
    let rainExposure: Double
    let lowSegments: Double
    let bridges: Double
    static let examples = [
        RouteLabCandidate(id: "River loop", minutes: 18, miles: 7, rainExposure: 1, lowSegments: 6, bridges: 0),
        RouteLabCandidate(id: "Inland connector", minutes: 32, miles: 12, rainExposure: 0.5, lowSegments: 1, bridges: 0),
        RouteLabCandidate(id: "Bridge crossing", minutes: 24, miles: 9, rainExposure: 0.7, lowSegments: 2, bridges: 1)
    ]
    func features(rain: Double, wind: Double) -> [Double] {
        let r = min(1, max(0, rain / 80)) * rainExposure
        let low = min(1, max(0, lowSegments / 8))
        return [minutes / 60, miles / 30, r, low, min(1, max(0, wind / 70)) * bridges, r * low]
    }
}

struct RouteLabModel {
    let weights: [Double]
    let trainingPairs: Int
    let initialLoss: Double
    let finalLoss: Double
    // Deterministic synthetic preference labels; no historical flood outcomes or user data.
    static func train() -> RouteLabModel {
        var state: UInt64 = 52026
        func random() -> Double {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return Double(state >> 11) / Double(UInt64.max >> 11)
        }
        let teacher = [0.25, 0.10, 0.30, 0.20, 0.15, 0.40]
        var pairs: [([Double], Double)] = []
        for _ in 0..<96 {
            let a = (0..<6).map { _ in random() }, b = (0..<6).map { _ in random() }
            let difference = zip(a, b).map(-)
            let delta = zip(difference, teacher).reduce(0) { $0 + $1.0 * $1.1 }
            pairs.append((difference, delta > 0 ? 1 : 0))
        }
        func loss(_ w: [Double]) -> Double {
            pairs.reduce(0) { sum, pair in
                let z = zip(pair.0, w).reduce(0) { $0 + $1.0 * $1.1 }
                let p = min(1 - 1e-9, max(1e-9, 1 / (1 + exp(-z))))
                return sum - pair.1 * log(p) - (1 - pair.1) * log(1 - p)
            } / Double(pairs.count)
        }
        var w = Array(repeating: 0.0, count: 6)
        let before = loss(w)
        for _ in 0..<240 {
            var gradient = Array(repeating: 0.0, count: 6)
            for (difference, label) in pairs {
                let z = zip(difference, w).reduce(0) { $0 + $1.0 * $1.1 }
                let error = 1 / (1 + exp(-z)) - label
                for i in w.indices { gradient[i] += error * difference[i] }
            }
            for i in w.indices { w[i] = max(0, w[i] - 0.5 * (gradient[i] / Double(pairs.count) + 0.01 * w[i])) }
        }
        return RouteLabModel(weights: w, trainingPairs: pairs.count, initialLoss: before, finalLoss: loss(w))
    }
    func contributions(_ candidate: RouteLabCandidate, rain: Double, wind: Double, urgency: Double) -> [Double] {
        let features = candidate.features(rain: rain, wind: wind)
        let adjusted = weights.enumerated().map { i, value in value * (i < 2 ? 0.5 + urgency * 2.5 : 1.5 - urgency * 0.5) }
        let scale = max(adjusted.reduce(0, +), 0.001)
        return zip(features, adjusted).map { 100 * $0 * $1 / scale }
    }
    func cost(_ candidate: RouteLabCandidate, rain: Double, wind: Double, urgency: Double) -> Double {
        contributions(candidate, rain: rain, wind: wind, urgency: urgency).reduce(0, +)
    }
}

struct RouteResearchLabView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var rain = 40.0
    @State private var wind = 35.0
    @State private var urgency = 0.3
    @State private var bridgeClosed = false
    private let model = RouteLabModel.train()
    private var ranked: [RouteLabCandidate] {
        RouteLabCandidate.examples.filter { !bridgeClosed || $0.bridges == 0 }.sorted {
            model.cost($0, rain: rain, wind: wind, urgency: urgency) < model.cost($1, rain: rain, wind: wind, urgency: urgency)
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("TRAVEL / ROUTE COMPARISON").font(AppType.label(10)).tracking(1.2)
                            Text("Understand your\nroute options.").font(AppType.heading(30))
                        }
                        Spacer()
                        FieldSketch(kind: .route).frame(width: 95, height: 100)
                    }
                    Label("Example routes · not driving directions", systemImage: "map").font(AppType.label(12)).foregroundStyle(AppPalette.accent)
                    Text("See how rain, wind and travel time can change a route choice. Adjust the conditions to compare three made-up example routes.").font(AppType.body(14))
                    VStack(alignment: .leading, spacing: 16) {
                        control("Rain over six hours", value: $rain, range: 0...80, unit: "mm")
                        control("Wind speed", value: $wind, range: 0...70, unit: "km/h")
                        VStack(alignment: .leading, spacing: 8) {
                            HStack { Text("Importance of a shorter trip"); Spacer(); Text(urgency < 0.5 ? "Lower" : "Higher") }
                            Slider(value: $urgency, in: 0...1).accessibilityLabel("Importance of a shorter trip")
                        }.font(AppType.label(12))
                        Toggle("Exclude bridge crossing", isOn: $bridgeClosed).font(AppType.label(13))
                        Text("Turn this on to leave the example bridge out of the comparison. It does not report a real road closure.").font(AppType.body(11))
                    }.padding(16).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                    Text("Your comparison").font(AppType.heading(23))
                    Text("A lower score means a closer match to these settings. It does not mean the route is safe or that flooding is unlikely.").font(AppType.body(12))
                    ForEach(Array(ranked.enumerated()), id: \.element.id) { rank, candidate in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(String(format: "%02d", rank + 1)).font(AppType.heading(24)).foregroundStyle(AppPalette.accent)
                                Text(candidate.id).font(AppType.label(16))
                                Spacer()
                                Text(String(format: "%.1f", model.cost(candidate, rain: rain, wind: wind, urgency: urgency))).font(AppType.heading(23)).monospacedDigit()
                            }
                            Text("\(Int(candidate.minutes)) min · \(Int(candidate.miles)) mi · \(Int(candidate.lowSegments)) assumed low-road segments").font(AppType.body(12))
                            let parts = model.contributions(candidate, rain: rain, wind: wind, urgency: urgency)
                            HStack(spacing: 3) {
                                ForEach(parts.indices, id: \.self) { index in
                                    Rectangle().fill([AppPalette.ink, AppPalette.accent, AppPalette.green, AppPalette.sand, AppPalette.blue, AppPalette.ink.opacity(0.45)][index])
                                        .frame(width: max(1, CGFloat(parts[index]) * 2), height: 6)
                                }
                            }.accessibilityHidden(true)
                            Text("What affects the score: time \(parts[0], specifier: "%.1f"), distance \(parts[1], specifier: "%.1f"), rain \(parts[2], specifier: "%.1f"), low road \(parts[3], specifier: "%.1f"), bridge wind \(parts[4], specifier: "%.1f"), rain × low road \(parts[5], specifier: "%.1f").").font(AppType.body(11))
                        }.padding(16).background(rank == 0 ? AppPalette.accentSurface : AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                    DisclosureGroup("How routes are compared") {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("The app learns how to weigh six route characteristics from 96 pairs of made-up examples. Your shorter-trip setting then changes the importance of time and distance. This does not use observed evacuation outcomes.")
                            Text("Features: normalized time, distance, rainfall exposure, assumed low-road count, wind × bridge exposure, and rain × low-road interaction. Labels come from a hand-set synthetic preference rule. The model learns that rule, not real-world route safety.")
                            Text("Training loss: \(model.initialLoss, specifier: "%.3f") → \(model.finalLoss, specifier: "%.3f"). This is training fit only, not held-out accuracy or field validation.")
                            Text("Learned coefficients: \(model.weights.map { String(format: "%.2f", $0) }.joined(separator: ", ")).")
                            Text("These candidate roads, lengths, exposures and closure assumptions are fictional. No elevation, road sensor or flood-depth data is supplied. This uses a standard learning method; no novel algorithm claim is made.")
                        }.font(AppType.body(12)).padding(.top, 12)
                    }.font(AppType.label(14))
                    VStack(alignment: .leading, spacing: 10) {
                        Text("For an actual evacuation").font(AppType.heading(20))
                        Text("Follow official local instructions and current closures. These example routes are never sent to navigation and cannot override a warning.").font(AppType.body(13))
                        Link("Open JaxReady", destination: URL(string: "https://www.jaxready.com/")!).font(AppType.label(14))
                    }.padding(16).background(AppPalette.sand.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))
                }.padding(20)
            }.background(AppPalette.paper).foregroundStyle(AppPalette.ink)
                .navigationTitle("Compare routes").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(AppPalette.accent)
    }
    private func control(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack { Text(title); Spacer(); Text("\(Int(value.wrappedValue)) \(unit)").monospacedDigit() }.font(AppType.label(12))
            Slider(value: value, in: range, step: 1).accessibilityLabel(title)
        }
    }
}

// User-entered recovery observations are stored locally, separately from simulated telemetry.
struct RecoveryFieldNote: Codable, Identifiable {
    var id = UUID()
    let date: Date
    let place: String
    let text: String
    var report: String {
        "RESILIENT ROOTS / PERSONAL RECOVERY NOTE\n\(date.ISO8601Format())\nPlace: \(place)\n\n\(text)\n\nUser-entered observations, not a professional assessment."
    }
}

struct RecoveryJournalView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("recoveryFieldNotes.v1") private var savedData = Data()
    @AppStorage("recoveryFieldNoteDraft.v1") private var draft = ""
    @AppStorage("recoveryFieldNotePlace.v1") private var place = ""
    @State private var notes: [RecoveryFieldNote] = []
    @State private var confirmation = false
    @State private var pendingDelete: RecoveryFieldNote?
    @FocusState private var focus: JournalField?
    private enum JournalField: Hashable { case place, observation }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("YOUR RECOVERY / FIELD NOTES").font(AppType.label(10)).tracking(1)
                            Text("Keep a record.\nOne day at a time.").font(AppType.heading(27))
                        }
                        Spacer(minLength: 0)
                        FieldSketch(kind: .checklist).frame(width: 80, height: 100)
                    }
                    Label("Works offline · stored in this app", systemImage: "internaldrive").font(AppType.label(12)).foregroundStyle(AppPalette.accent)
                    Text("Write down what you noticed, where it happened, and questions for your next inspection. Avoid entering passwords or account numbers.").font(AppType.body(13))
                    VStack(alignment: .leading, spacing: 12) {
                        TextField("Room or place, e.g. kitchen", text: $place).font(AppType.label(15))
                            .textFieldStyle(.roundedBorder).accessibilityLabel("Note location").focused($focus, equals: .place)
                        TextEditor(text: $draft).font(AppType.body(15)).frame(minHeight: 150)
                            .scrollContentBackground(.hidden).padding(8).background(AppPalette.paper, in: RoundedRectangle(cornerRadius: 8))
                            .accessibilityLabel("Recovery observation").focused($focus, equals: .observation)
                        Text("\(draft.count)/2000 characters · draft saved automatically").font(AppType.body(10)).foregroundStyle(AppPalette.ink.opacity(0.65))
                        Button {
                            let note = RecoveryFieldNote(date: Date(), place: place.trimmingCharacters(in: .whitespacesAndNewlines), text: draft.trimmingCharacters(in: .whitespacesAndNewlines))
                            notes.insert(note, at: 0)
                            savedData = (try? JSONEncoder().encode(notes)) ?? savedData
                            draft = ""; confirmation = true; focus = nil
                        } label: {
                            Label("Save observation", systemImage: "square.and.arrow.down").font(AppType.label(14))
                                .frame(maxWidth: .infinity, minHeight: 48).foregroundStyle(AppPalette.paper)
                                .background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain).disabled(place.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        if confirmation { Label("Observation saved on this device", systemImage: "checkmark.circle.fill").font(AppType.label(12)).foregroundStyle(AppPalette.accent) }
                    }.padding(16).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                    Text("Your observations").font(AppType.heading(22))
                    if notes.isEmpty {
                        Text("Your first saved observation will appear here. Photos and sensor readings are not attached to these text notes.").font(AppType.body(13))
                    }
                    ForEach(notes) { note in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(note.place).font(AppType.label(16))
                                    Text(note.date.formatted(date: .abbreviated, time: .shortened)).font(AppType.body(11))
                                }
                                Spacer()
                                ShareLink(item: note.report) { Image(systemName: "square.and.arrow.up").frame(width: 44, height: 44) }.accessibilityLabel("Share observation for \(note.place)")
                                Button(role: .destructive) { pendingDelete = note } label: { Image(systemName: "trash").frame(width: 44, height: 44) }
                                    .accessibilityLabel("Delete observation for \(note.place)")
                            }
                            Text(note.text).font(AppType.body(14)).textSelection(.enabled)
                        }.padding(16).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 12))
                    }
                    Text("Notes record what you enter. They cannot establish structural, electrical, or re-entry safety. Follow official instructions and qualified inspections.").font(AppType.body(11))
                }.padding(20)
            }.scrollDismissesKeyboard(.interactively).background(AppPalette.paper).foregroundStyle(AppPalette.ink)
                .navigationTitle("Recovery journal").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
                    ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done typing") { focus = nil } }
                }
                .confirmationDialog("Delete this observation?", isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }), titleVisibility: .visible) {
                    Button("Delete observation", role: .destructive) {
                        if let id = pendingDelete?.id { notes.removeAll { $0.id == id }; savedData = (try? JSONEncoder().encode(notes)) ?? savedData }
                        pendingDelete = nil
                    }
                    Button("Cancel", role: .cancel) { pendingDelete = nil }
                }
        }.tint(AppPalette.accent)
            .onAppear { notes = (try? JSONDecoder().decode([RecoveryFieldNote].self, from: savedData)) ?? [] }
            .onChange(of: draft) { _, value in if value.count > 2000 { draft = String(value.prefix(2000)) }; if !value.isEmpty { confirmation = false } }
            .onChange(of: place) { _, value in if value.count > 120 { place = String(value.prefix(120)) } }
    }
}

// MARK: - Roots Beacon room visits. Real user records are separate from sample telemetry.
import PhotosUI

struct BeaconVisit: Codable, Identifiable {
    var id: UUID
    var date: Date
    var room: String
    var stage: String
    var observation: String
    var nextAction: String
    var photoName: String?
    var actionAdded: Bool
    var report: String {
        "Room: \(room)\nRecorded: \(date.ISO8601Format())\nStage reported by user: \(stage)\nObservation: \(observation)\nFollow-up: \(nextAction.isEmpty ? "None recorded" : nextAction)\nPhoto: \(photoName ?? "None attached")\n"
    }
}

@MainActor
final class BeaconVisitStore: ObservableObject {
    static let shared = BeaconVisitStore()
    @Published private(set) var visits: [BeaconVisit]
    private let storage: UserDefaults
    let folder: URL
    let isDemo: Bool
    init(storage: UserDefaults = .standard, folder: URL? = nil, isDemo: Bool = false) {
        self.isDemo = isDemo
        self.storage = storage
        self.folder = folder ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("BeaconVisits", isDirectory: true)
        visits = storage.data(forKey: "rootsBeaconVisits.v1").flatMap { try? JSONDecoder().decode([BeaconVisit].self, from: $0) } ?? []
    }
    var rooms: [String] {
        let names = Array(Set(visits.map(\.room))).sorted()
        return isDemo ? ["Kitchen", "Living room", "Entryway"].filter { names.contains($0) } + names.filter { !["Kitchen", "Living room", "Entryway"].contains($0) } : names
    }
    func history(_ room: String) -> [BeaconVisit] { visits.filter { $0.room == room }.sorted { $0.date > $1.date } }
    func add(room: String, stage: String, observation: String, nextAction: String, photo: Data?) throws {
        let room = room.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = observation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !room.isEmpty, !note.isEmpty else { throw NSError(domain: "RootsBeacon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Enter a room and an observation."]) }
        let canonical = rooms.first { $0.caseInsensitiveCompare(room) == .orderedSame } ?? room
        let id = UUID(), photoName = photo == nil ? nil : UUID().uuidString + ".jpg"
        if let photo, let photoName {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try photo.write(to: folder.appendingPathComponent(photoName), options: .atomic)
        }
        let record = BeaconVisit(id: id, date: Date(), room: canonical, stage: stage, observation: note, nextAction: nextAction.trimmingCharacters(in: .whitespacesAndNewlines), photoName: photoName, actionAdded: false)
        let updated = [record] + visits
        storage.set(try JSONEncoder().encode(updated), forKey: "rootsBeaconVisits.v1")
        visits = updated
    }
    func markActionAdded(_ id: UUID) {
        guard let index = visits.firstIndex(where: { $0.id == id }) else { return }
        var updated = visits; updated[index].actionAdded = true
        guard let data = try? JSONEncoder().encode(updated) else { return }
        storage.set(data, forKey: "rootsBeaconVisits.v1"); visits = updated
    }
    func photoURL(_ visit: BeaconVisit) -> URL? { visit.photoName.map { folder.appendingPathComponent($0) } }
    func export(room: String) throws -> [URL] {
        let records = history(room)
        let report = (isDemo ? "ROOTS BEACON / SAMPLE HOME — ILLUSTRATED RECORDS, NOT ACTUAL DAMAGE\n\n" : "ROOTS BEACON / ROOM RECOVERY RECORD\n\n") + records.map(\.report).joined(separator: "\n---\n\n") + "\nThese are user-entered observations and photos, not a professional inspection or certification of safety. Sensor samples are not included.\n"
        let reportURL = FileManager.default.temporaryDirectory.appendingPathComponent("Roots-Beacon-\(UUID().uuidString).txt")
        try report.write(to: reportURL, atomically: true, encoding: .utf8)
        return [reportURL] + records.compactMap { photoURL($0) }.filter { FileManager.default.fileExists(atPath: $0.path) }
    }
}

struct BeaconEntryCard: View {
    @ObservedObject private var store = BeaconVisitStore.shared
    var open: () -> Void
    var body: some View {
        Button(action: open) {
            HStack(spacing: 14) {
                FieldSketch(kind: .checklist).frame(width: 72, height: 82)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Roots Beacon").font(AppType.heading(24))
                    Text("Your home, room by room").font(AppType.label(13))
                    Text(store.visits.isEmpty ? "Keep photos, observations and follow-up tasks together." : "Rooms: \(store.rooms.count) · Visits: \(store.visits.count)")
                        .font(AppType.body(12))
                }
                Spacer(minLength: 0); Image(systemName: "arrow.up.right")
            }.foregroundStyle(AppPalette.ink).padding(18)
                .background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain)
    }
}

struct RootsBeaconView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store: BeaconVisitStore
    @State private var adding = false
    @State private var showingDemo = false
    init(store: BeaconVisitStore = .shared) { _store = ObservedObject(wrappedValue: store) }
    @State private var showingStation = false
    @State private var roomForNewVisit = ""
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("ROOTS BEACON / YOUR RECOVERY RECORD").font(AppType.label(9)).tracking(1)
                            Text(store.isDemo ? "One home.\nThree rooms." : "Keep track of\nevery room.").font(AppType.heading(29))
                        }
                        Spacer(); FieldSketch(kind: .checklist).frame(width: 85, height: 100)
                    }
                    Text(store.isDemo ? "A Jacksonville home’s recovery, from the first record to the next repair." : "Keep a dated record of what you see, add a photo, and turn the next step into a recovery task. Return after each visit to see what has changed.").font(AppType.body(14))
                    if store.isDemo {
                        Label("SAMPLE HOME · ILLUSTRATED RECORDS", systemImage: "house.fill")
                            .font(AppType.label(10)).tracking(0.6).foregroundStyle(AppPalette.accent)
                    } else {
                        Button { showingDemo = true } label: {
                            HStack {
                                Image(systemName: "play.rectangle.fill").font(.title2)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Walk through a sample home").font(AppType.label(15))
                                    Text("Room records, repair progress and sensor trends").font(AppType.body(12))
                                }
                                Spacer(); Image(systemName: "arrow.up.right")
                            }.padding(17).foregroundStyle(AppPalette.ink)
                                .background(AppPalette.sand.opacity(0.24), in: RoundedRectangle(cornerRadius: 14))
                        }.buttonStyle(.plain)
                    }
                    Button { roomForNewVisit = ""; adding = true } label: {
                        Label("Record a room visit", systemImage: "plus.viewfinder").font(AppType.label(16))
                            .frame(maxWidth: .infinity, minHeight: 52).foregroundStyle(AppPalette.paper)
                            .background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain)
                    HStack {
                        Label("Rooms: \(store.rooms.count)", systemImage: "house")
                        Spacer(); Label("Visits: \(store.visits.count)", systemImage: "clock")
                    }.font(AppType.label(13)).foregroundStyle(AppPalette.accent)
                    if store.isDemo && store.visits.contains(where: { $0.actionAdded }) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Sample follow-ups").font(AppType.heading(20))
                            ForEach(store.visits.filter { $0.actionAdded }) { visit in
                                Label("\(visit.room): \(visit.nextAction)", systemImage: "checklist").font(AppType.body(13))
                            }
                        }.padding(16).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 13))
                    }
                    if store.rooms.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Start with one room").font(AppType.heading(21))
                            Text("For example, record a kitchen observation and a question for an inspector. Add a later visit to keep the history together. Only document from a location you are allowed to access safely.").font(AppType.body(14))
                        }.padding(18).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                    }
                    ForEach(store.rooms, id: \.self) { room in
                        NavigationLink(value: room) {
                            VStack(alignment: .leading, spacing: 10) {
                                if let latest = store.history(room).first, let url = store.photoURL(latest), let image = UIImage(contentsOfFile: url.path) {
                                    Image(uiImage: image).resizable().scaledToFill().frame(height: 135).frame(maxWidth: .infinity).clipped().clipShape(RoundedRectangle(cornerRadius: 9))
                                }
                                HStack { Text(room).font(AppType.heading(22)); Spacer(); Image(systemName: "chevron.right") }
                                if let latest = store.history(room).first {
                                    Text(latest.stage).font(AppType.label(12)).foregroundStyle(AppPalette.accent)
                                    Text(latest.observation).font(AppType.body(13)).lineLimit(2)
                                    Text("Visits: \(store.history(room).count) · latest \(latest.date.formatted(date: .abbreviated, time: .shortened))").font(AppType.body(11))
                                }
                            }.foregroundStyle(AppPalette.ink).padding(18).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                        }.buttonStyle(.plain)
                    }
                    Button { showingStation = true } label: {
                        HStack {
                            Image(systemName: "cpu").font(.system(size: 25))
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Room monitoring").font(AppType.label(15))
                                Text("CubeSat-inspired design and sample sensor readings").font(AppType.body(12))
                            }; Spacer(); Image(systemName: "arrow.up.right")
                        }.foregroundStyle(AppPalette.ink).padding(16).background(AppPalette.sand.opacity(0.2), in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain)
                    Text("Records stay in this app until you choose to share them. Visits are your observations, not a safety inspection. Sample sensor readings stay separate from these records.").font(AppType.body(11))
                }.padding(20)
            }.background(AppPalette.paper).foregroundStyle(AppPalette.ink)
                .navigationTitle("Roots Beacon").navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: String.self) { room in BeaconRoomView(room: room, store: store) }
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(AppPalette.accent)
            .sheet(isPresented: $adding) { BeaconNewVisitView(initialRoom: roomForNewVisit, store: store) }
            .sheet(isPresented: $showingDemo) { RootsBeaconView(store: .sampleHome) }
            .sheet(isPresented: $showingStation) { BeaconStationView() }
    }
}

struct BeaconNewVisitView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store: BeaconVisitStore
    @State private var room: String
    @State private var stage = "Documenting conditions"
    @State private var observation = ""
    @State private var nextAction = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var loadingPhoto = false
    @State private var error: String?
    init(initialRoom: String = "", store: BeaconVisitStore = .shared) {
        _room = State(initialValue: initialRoom); _store = ObservedObject(wrappedValue: store)
    }
    var body: some View {
        NavigationStack {
            Form {
                if store.isDemo {
                    Section {
                        Label("Sample home · your real records stay separate", systemImage: "house")
                        Button("Fill a sample follow-up visit") {
                            if room.isEmpty { room = "Kitchen" }
                            stage = "Requesting review"
                            observation = "Cleanup photographs organized. Waiting for a qualified inspection before closing the repair record."
                            nextAction = "Arrange a follow-up inspection"
                            photoData = BeaconSampleArtwork.image(room: room, repaired: true).jpegData(compressionQuality: 0.85)
                        }
                    }
                }
                Section("Room") {
                    TextField("Room name, e.g. Kitchen", text: $room).accessibilityLabel("Room name")
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Current stage").font(AppType.label(12))
                        Picker("Current stage", selection: $stage) {
                            ForEach(["Documenting conditions", "Waiting for help", "Repairs underway", "Requesting review"], id: \.self) { Text($0) }
                        }.labelsHidden().pickerStyle(.menu)
                    }
                }
                Section("What did you notice?") {
                    TextEditor(text: $observation).frame(minHeight: 100).accessibilityLabel("Room observation")
                    Text("Describe what you can observe. Avoid entering account numbers or other sensitive details.").font(.footnote)
                }
                Section("Photo (optional)") {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) { Label("Choose a room photo", systemImage: "photo") }
                    if loadingPhoto { ProgressView("Preparing photo…") }
                    if let photoData, let image = UIImage(data: photoData) { Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 180) }
                    Text("A smaller JPEG copy is stored locally with this visit. The original stays in your photo library. It is not uploaded for AI analysis.").font(.footnote)
                }
                Section("Your next step (optional)") {
                    TextField("e.g. Ask an inspector about the outlet", text: $nextAction).accessibilityLabel("Visit follow-up")
                    Text("You can add this to your Recovery checklist after saving.").font(.footnote)
                }
                if let error { Text(error).foregroundStyle(.red) }
            }.scrollContentBackground(.hidden).background(AppPalette.paper).scrollDismissesKeyboard(.interactively)
                .navigationTitle("Room visit").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save visit") {
                            do { try store.add(room: room, stage: stage, observation: observation, nextAction: nextAction, photo: photoData); dismiss() }
                            catch { self.error = "The visit could not be saved. Please try again." }
                        }.disabled(room.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || observation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || loadingPhoto)
                    }
                }
        }.tint(AppPalette.accent)
            .task(id: selectedPhoto) {
                guard let selectedPhoto else { return }
                loadingPhoto = true; photoData = nil; error = nil
                defer { if self.selectedPhoto == selectedPhoto { loadingPhoto = false } }
                do {
                    guard let data = try await selectedPhoto.loadTransferable(type: Data.self), let image = UIImage(data: data), image.size.width > 0, image.size.height > 0 else { throw CocoaError(.fileReadCorruptFile) }
                    guard !Task.isCancelled, self.selectedPhoto == selectedPhoto else { return }
                    let factor = min(1, 1400 / max(image.size.width, image.size.height))
                    let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
                    let format = UIGraphicsImageRendererFormat(); format.scale = 1
                    let scaled = UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
                    photoData = scaled.jpegData(compressionQuality: 0.8)
                    if photoData == nil { throw CocoaError(.fileReadCorruptFile) }
                } catch { if !Task.isCancelled { self.error = "This photo could not be opened. Choose another image or save without a photo." } }
            }
    }
}

struct BeaconRoomView: View {
    let room: String
    @ObservedObject private var store: BeaconVisitStore
    @ObservedObject private var tasks = TaskManager.shared
    init(room: String, store: BeaconVisitStore = .shared) { self.room = room; _store = ObservedObject(wrappedValue: store) }
    @State private var adding = false
    @State private var exportBundle: BeaconExportBundle?
    @State private var error: String?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(room).font(AppType.heading(30))
                if store.isDemo { BeaconRoomConditionsView(room: room) }
                Text("Each visit adds to this room’s history. Stages describe your reported progress, not whether the room is safe to occupy.").font(AppType.body(13))
                HStack {
                    Button { adding = true } label: { Label("Add visit", systemImage: "plus") }
                    Spacer()
                    Button {
                        do { exportBundle = BeaconExportBundle(files: try store.export(room: room)) }
                        catch { self.error = "The room record could not be prepared for sharing." }
                    } label: { Label("Share room record", systemImage: "square.and.arrow.up") }
                }.font(AppType.label(13)).frame(minHeight: 44)
                ForEach(store.history(room)) { visit in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(visit.date.formatted(date: .abbreviated, time: .shortened)).font(AppType.label(14))
                        Text(visit.stage).font(AppType.label(12)).foregroundStyle(AppPalette.accent)
                        if let url = store.photoURL(visit), let image = UIImage(contentsOfFile: url.path) {
                            Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 250).clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        Text(visit.observation).font(AppType.body(15))
                        if !visit.nextAction.isEmpty {
                            Label(visit.nextAction, systemImage: "arrow.turn.down.right").font(AppType.body(13))
                            Button {
                                let title = "\(room): \(visit.nextAction)"
                                if !store.isDemo && !tasks.tasks.contains(where: { $0.title.caseInsensitiveCompare(title) == .orderedSame }) { tasks.addTask(title, priority: .medium, category: .recovery) }
                                store.markActionAdded(visit.id)
                            } label: { Label(visit.actionAdded ? (store.isDemo ? "Added to sample checklist" : "Added to recovery checklist") : (store.isDemo ? "Add follow-up to sample checklist" : "Add follow-up to checklist"), systemImage: visit.actionAdded ? "checkmark.circle.fill" : "checklist") }
                                .font(AppType.label(13)).frame(minHeight: 44).disabled(visit.actionAdded)
                        }
                    }.padding(18).frame(maxWidth: .infinity, alignment: .leading).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                }
            }.padding(20)
        }.background(AppPalette.paper).foregroundStyle(AppPalette.ink).tint(AppPalette.accent)
            .navigationTitle("Room history").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $adding) { BeaconNewVisitView(initialRoom: room, store: store) }
            .sheet(item: $exportBundle) { BeaconShareSheet(files: $0.files) }
            .alert("Room record", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) { Button("OK") { error = nil } } message: { Text(error ?? "") }
    }
}

struct BeaconExportBundle: Identifiable {
    let id = UUID()
    let files: [URL]
}

struct BeaconShareSheet: UIViewControllerRepresentable {
    let files: [URL]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: files, applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

// Isolated, reproducible recording content. Never replaces the user's visits.
extension BeaconVisitStore {
    static let sampleHome: BeaconVisitStore = {
        let defaults = UserDefaults(suiteName: "RootsBeacon.SampleHome.v1")!
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("BeaconSampleHome", isDirectory: true)
        let store = BeaconVisitStore(storage: defaults, folder: folder, isDemo: true)
        // Rebuild only the isolated sample on launch, so every recording starts with six visits.
        let descriptions = [
            ("Kitchen", "Water marks documented along the lower cabinets. Photograph each affected surface before cleanup.", "Lower cabinets removed for repair. Earlier images retained for the contractor's review.", "Ask the contractor to review the cabinet repair"),
            ("Living room", "Flooring and skirting photographed. Keep the first visit with the repair record.", "Damaged flooring removed. Follow-up images show the work completed so far.", "Schedule a flooring assessment"),
            ("Entryway", "Entry wall and door trim documented before cleanup.", "Door trim replaced. Keep the earlier record until the insurance review is complete.", "Organize records for the insurance review")
        ]
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var records: [BeaconVisit] = []
            for (room, first, latest, action) in descriptions {
                for repaired in [false, true] {
                    let name = UUID().uuidString + ".jpg"
                    guard let data = BeaconSampleArtwork.image(room: room, repaired: repaired).jpegData(compressionQuality: 0.85) else { continue }
                    try data.write(to: folder.appendingPathComponent(name), options: .atomic)
                    records.append(BeaconVisit(id: UUID(), date: Calendar.current.date(byAdding: .day, value: repaired ? -1 : -5, to: Date())!, room: room, stage: repaired ? "Repairs underway" : "Documenting conditions", observation: repaired ? latest : first, nextAction: repaired ? action : "Document conditions before cleanup", photoName: name, actionAdded: false))
                }
            }
            defaults.set(try JSONEncoder().encode(records), forKey: "rootsBeaconVisits.v1")
            store.visits = records
        } catch { /* Keep the sample empty if storage is unavailable. Real records are untouched. */ }
        return store
    }()
}

private enum BeaconSampleArtwork {
    static func image(room: String, repaired: Bool) -> UIImage {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: 960, height: 560), format: format).image { renderer in
            let c = renderer.cgContext
            let ink = UIColor(red: 0.12, green: 0.27, blue: 0.19, alpha: 1)
            func polygon(_ points: [CGPoint], _ color: UIColor) {
                c.beginPath(); c.move(to: points[0]); for p in points.dropFirst() { c.addLine(to: p) }; c.closePath()
                c.setFillColor(color.cgColor); c.fillPath()
            }
            func box(_ rect: CGRect, _ color: UIColor) { c.setFillColor(color.cgColor); c.fill(rect); c.setStrokeColor(ink.withAlphaComponent(0.45).cgColor); c.setLineWidth(2); c.stroke(rect) }
            UIColor(red: 0.92, green: 0.93, blue: 0.87, alpha: 1).setFill(); c.fill(CGRect(x: 0, y: 0, width: 960, height: 560))
            polygon([CGPoint(x:70,y:400),CGPoint(x:510,y:295),CGPoint(x:895,y:395),CGPoint(x:480,y:525)], UIColor(red:0.75,green:0.69,blue:0.55,alpha:1))
            polygon([CGPoint(x:70,y:110),CGPoint(x:510,y:55),CGPoint(x:510,y:295),CGPoint(x:70,y:400)], UIColor(red:0.86,green:0.88,blue:0.79,alpha:1))
            polygon([CGPoint(x:510,y:55),CGPoint(x:895,y:125),CGPoint(x:895,y:395),CGPoint(x:510,y:295)], UIColor(red:0.79,green:0.83,blue:0.73,alpha:1))
            box(CGRect(x:160,y:145,width:190,height:130),UIColor(red:0.69,green:0.79,blue:0.79,alpha:1))
            c.setStrokeColor(UIColor.white.cgColor);c.setLineWidth(7);c.move(to:CGPoint(x:255,y:145));c.addLine(to:CGPoint(x:255,y:275));c.move(to:CGPoint(x:160,y:210));c.addLine(to:CGPoint(x:350,y:210));c.strokePath()
            if room == "Kitchen" {
                box(CGRect(x:555,y:245,width:260,height:120), repaired ? UIColor(red:0.65,green:0.74,blue:0.60,alpha:1) : UIColor(red:0.52,green:0.58,blue:0.43,alpha:1))
                box(CGRect(x:545,y:233,width:280,height:18),UIColor(red:0.93,green:0.90,blue:0.79,alpha:1))
                for x in stride(from: 570, through: 750, by: 60) { box(CGRect(x:CGFloat(x),y:270,width:43,height:70),UIColor(red:0.73,green:0.79,blue:0.65,alpha:1)) }
                box(CGRect(x:650,y:220,width:85,height:17),ink.withAlphaComponent(0.8))
            } else if room == "Living room" {
                box(CGRect(x:260,y:315,width:300,height:95),UIColor(red:0.37,green:0.51,blue:0.38,alpha:1))
                box(CGRect(x:275,y:280,width:270,height:65),UIColor(red:0.48,green:0.61,blue:0.45,alpha:1))
                box(CGRect(x:590,y:370,width:145,height:28),UIColor(red:0.61,green:0.47,blue:0.30,alpha:1))
            } else {
                box(CGRect(x:635,y:145,width:115,height:215),UIColor(red:0.55,green:0.66,blue:0.49,alpha:1))
                box(CGRect(x:710,y:250,width:10,height:10),UIColor(red:0.87,green:0.68,blue:0.30,alpha:1))
                box(CGRect(x:220,y:335,width:160,height:65),UIColor(red:0.62,green:0.48,blue:0.31,alpha:1))
            }
            if !repaired {
                polygon([CGPoint(x:70,y:350),CGPoint(x:510,y:265),CGPoint(x:895,y:350),CGPoint(x:895,y:395),CGPoint(x:480,y:525),CGPoint(x:70,y:400)],UIColor(red:0.43,green:0.53,blue:0.42,alpha:0.48))
                c.setStrokeColor(ink.withAlphaComponent(0.5).cgColor);c.setLineWidth(3);c.setLineDash(phase:0,lengths:[10,8]);c.move(to:CGPoint(x:70,y:350));c.addLine(to:CGPoint(x:510,y:265));c.addLine(to:CGPoint(x:895,y:350));c.strokePath();c.setLineDash(phase:0,lengths:[])
            }
            let attrs: [NSAttributedString.Key:Any] = [.font:UIFont.systemFont(ofSize:19,weight:.semibold),.foregroundColor:ink]
            ("ILLUSTRATED SAMPLE / " + room.uppercased()).draw(at:CGPoint(x:35,y:25),withAttributes:attrs)
            (repaired ? "FOLLOW-UP RECORD" : "FIRST VISIT").draw(at:CGPoint(x:35,y:510),withAttributes:attrs)
        }
    }
}

private struct BeaconRoomConditionsView: View {
    let room: String
    @State private var latest = true
    private var humidity: [Double] { room == "Kitchen" ? [86,82,77,72,68] : room == "Entryway" ? [82,78,73,68,64] : [84,80,75,70,66] }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Label("Room conditions", systemImage: "humidity.fill").font(AppType.heading(20)); Spacer() }
            Text("SIMULATED SENSOR TREND").font(AppType.label(9)).tracking(1).foregroundStyle(AppPalette.accent)
            HStack(spacing: 10) {
                reading(latest ? "\(Int(humidity.last!))%" : "\(Int(humidity.first!))%", label: "Relative humidity")
                reading(latest ? "25.8°C" : "27.1°C", label: "Temperature")
            }
            HStack {
                Button("First visit") { withAnimation(.easeInOut(duration: 0.3)) { latest = false } }.buttonStyle(.borderedProminent).tint(latest ? AppPalette.paper : AppPalette.accent).foregroundStyle(latest ? AppPalette.ink : AppPalette.paper)
                Button("Latest visit") { withAnimation(.easeInOut(duration: 0.3)) { latest = true } }.buttonStyle(.borderedProminent).tint(latest ? AppPalette.accent : AppPalette.paper).foregroundStyle(latest ? AppPalette.paper : AppPalette.ink)
                Spacer()
            }.font(AppType.label(12))
            Chart(Array(humidity.enumerated()), id: \.offset) { item in
                AreaMark(x: .value("Sample visit", item.offset + 1), yStart: .value("Baseline", 50), yEnd: .value("Humidity", item.element)).foregroundStyle(AppPalette.accent.opacity(0.12))
                LineMark(x: .value("Sample visit", item.offset + 1), y: .value("Humidity", item.element)).foregroundStyle(AppPalette.accent).lineStyle(StrokeStyle(lineWidth: 3))
                PointMark(x: .value("Sample visit", item.offset + 1), y: .value("Humidity", item.element)).foregroundStyle(AppPalette.accent)
                if item.offset == (latest ? 4 : 0) { RuleMark(x: .value("Selected visit", item.offset + 1)).foregroundStyle(AppPalette.ink.opacity(0.4)).lineStyle(StrokeStyle(lineWidth: 1, dash: [4,4])) }
            }.chartYScale(domain: 50...100).frame(height: 130).accessibilityLabel("Simulated relative humidity falls from \(Int(humidity.first!)) to \(Int(humidity.last!)) percent across five sample readings")
            Text("Humidity is 18 percentage points lower in this example. A lower reading does not confirm that hidden materials are dry or that a room is safe.").font(AppType.body(12))
            Text("Illustrative readings only · no device connected").font(AppType.body(10)).foregroundStyle(AppPalette.ink.opacity(0.65))
        }.padding(17).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 16))
    }
    private func reading(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(value).font(AppType.heading(30)).contentTransition(.numericText()); Text(label).font(AppType.body(11)) }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
