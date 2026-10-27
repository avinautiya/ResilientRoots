import SwiftUI

enum AppPalette {
    static let ink = Color(red: 0.12, green: 0.24, blue: 0.17)
    static let paper = Color(red: 0.955, green: 0.966, blue: 0.935)
    static let surface = Color(red: 0.995, green: 0.997, blue: 0.985)
    static let sand = Color(red: 0.91, green: 0.74, blue: 0.41)
    static let accent = Color(red: 0.23, green: 0.43, blue: 0.25)
    static let blue = Color(red: 0.48, green: 0.61, blue: 0.48)
    static let green = Color(red: 0.25, green: 0.48, blue: 0.27)
    static let accentSurface = accent.opacity(0.10)
    static let rule: CGFloat = 1 / UIScreen.main.scale
}

// A shared waterline, rather than a decorative card, ties the screens together.
struct Waterline: Shape {
    var phase: Double = 0
    var animatableData: Double { get { phase } set { phase = newValue } }
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for i in 0...80 {
            let x = CGFloat(i) / 80 * rect.width
            let angle: Double = Double(i) / 80.0 * Double.pi * 3.0 + phase
            let y: CGFloat = rect.midY + CGFloat(sin(angle)) * rect.height * 0.22
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        return path
    }
}

struct FloodLandscape: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var dark = false
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { timeline in
            Canvas { (context: inout GraphicsContext, size: CGSize) in
                let phase: Double = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate * 0.35
                drawScene(context, size: size, time: phase)
            }
        }.accessibilityHidden(true).allowsHitTesting(false)
    }
    private func drawScene(_ context: GraphicsContext, size: CGSize, time: Double) {
        let waterY = size.height * 0.66
        // Rooflines and a depth staff reference the same neighborhood as the flood lab.
        for i in 0..<3 {
            let x = size.width * (0.12 + CGFloat(i) * 0.26)
            let w = size.width * 0.16
            let y = waterY - size.height * (i == 1 ? 0.42 : 0.31)
            var house = Path()
            house.move(to: CGPoint(x: x, y: waterY)); house.addLine(to: CGPoint(x: x, y: y + w * 0.55))
            house.addLine(to: CGPoint(x: x + w / 2, y: y)); house.addLine(to: CGPoint(x: x + w, y: y + w * 0.55))
            house.addLine(to: CGPoint(x: x + w, y: waterY))
            context.stroke(house, with: .color(dark ? AppPalette.paper.opacity(0.55) : AppPalette.ink.opacity(0.6)), lineWidth: 1.5)
            let window = CGRect(x: x + w * 0.36, y: y + w * 0.7, width: w * 0.25, height: w * 0.25)
            context.fill(Path(window), with: .color(dark ? AppPalette.paper.opacity(0.4) : AppPalette.accent.opacity(0.35)))
        }
        for band in 0..<4 {
            var wave = Path()
            for i in 0...80 {
                let x = CGFloat(i) / 80 * size.width
                let angle: Double = Double(i) / 80.0 * Double.pi * 3.0 + time + Double(band) * 0.8
                let oscillation: CGFloat = CGFloat(sin(angle)) * size.height * 0.035
                let y: CGFloat = waterY + CGFloat(band) * size.height * 0.10 + oscillation
                if i == 0 { wave.move(to: CGPoint(x: x, y: y)) } else { wave.addLine(to: CGPoint(x: x, y: y)) }
            }
            wave.addLine(to: CGPoint(x: size.width, y: size.height)); wave.addLine(to: CGPoint(x: 0, y: size.height)); wave.closeSubpath()
            context.fill(wave, with: .color((band % 2 == 0 ? AppPalette.accent : AppPalette.blue).opacity(dark ? 0.42 : 0.18)))
        }
        let gaugeX = size.width * 0.91
        var staff = Path(); staff.move(to: CGPoint(x: gaugeX, y: size.height * 0.2)); staff.addLine(to: CGPoint(x: gaugeX, y: size.height * 0.92))
        for i in 0..<6 {
            let y = size.height * (0.25 + CGFloat(i) * 0.11)
            staff.move(to: CGPoint(x: gaugeX - (i % 2 == 0 ? 8 : 4), y: y)); staff.addLine(to: CGPoint(x: gaugeX, y: y))
        }
        context.stroke(staff, with: .color(dark ? AppPalette.paper.opacity(0.65) : AppPalette.accent), lineWidth: 1.2)
    }
}

enum AppType {
    static func heading(_ size: CGFloat) -> Font { .custom("AvenirNext-Bold", size: size, relativeTo: .title) }
    static func body(_ size: CGFloat = 16) -> Font { .custom("AvenirNext-Regular", size: size, relativeTo: .body) }
    static func label(_ size: CGFloat = 12) -> Font { .custom("AvenirNext-DemiBold", size: size, relativeTo: .subheadline) }
}

// Drawn geography gives the app a shared visual identity without stock decoration.
struct CoastalArtwork: View {
    var route = false
    var dark = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 12, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate * 0.28
                draw(context, size: size, phase: t)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
    private func draw(_ c: GraphicsContext, size: CGSize, phase: Double) {
        let w = size.width, h = size.height
        // Contours follow a meandering shore, with a slow tide below it.
        for band in 0..<7 {
            var p = Path()
            for i in 0...70 {
                let x = CGFloat(i) / 70 * w
                let angle = Double(i) / 70 * 5 + phase * 0.4
                let y = h * (0.45 + CGFloat(band) * 0.085) + CGFloat(sin(angle)) * h * 0.09
                if i == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
            }
            if band < 3 {
                p.addLine(to: CGPoint(x: w, y: h)); p.addLine(to: CGPoint(x: 0, y: h)); p.closeSubpath()
                c.fill(p, with: .color((band == 0 ? AppPalette.blue : AppPalette.accent).opacity(dark ? 0.35 : 0.15)))
            } else {
                c.stroke(p, with: .color((dark ? AppPalette.paper : AppPalette.accent).opacity(0.17)), lineWidth: 1)
            }
        }
        var lane = Path()
        lane.move(to: CGPoint(x: w * 0.12, y: h * 0.46))
        lane.addCurve(to: CGPoint(x: w * 0.85, y: h * 0.14), control1: CGPoint(x: w * 0.50, y: h * 0.46), control2: CGPoint(x: w * 0.44, y: h * 0.12))
        c.stroke(lane, with: .color((dark ? AppPalette.paper : AppPalette.surface).opacity(0.9)), style: StrokeStyle(lineWidth: route ? 5 : 3, lineCap: .round, dash: route ? [5, 5] : []))
        for i in 0..<3 {
            let x = w * (0.18 + CGFloat(i) * 0.23)
            let y = h * (i == 1 ? 0.13 : 0.29)
            let unit = min(w * 0.15, h * 0.20)
            let box = CGRect(x: x, y: y, width: unit, height: unit * 0.75)
            c.fill(Path(roundedRect: box, cornerRadius: 2), with: .color(i == 1 ? AppPalette.sand : (dark ? AppPalette.paper : AppPalette.surface)))
            var roof = Path(); roof.move(to: CGPoint(x: x - 3, y: y)); roof.addLine(to: CGPoint(x: x + unit / 2, y: y - unit * 0.47)); roof.addLine(to: CGPoint(x: x + unit + 3, y: y)); roof.closeSubpath()
            c.fill(roof, with: .color(dark ? AppPalette.blue : AppPalette.ink))
            c.fill(Path(CGRect(x: x + unit * 0.38, y: y + unit * 0.27, width: unit * 0.22, height: unit * 0.48)), with: .color(AppPalette.accent))
        }
        let marker = CGPoint(x: w * 0.83, y: h * 0.14)
        c.fill(Path(ellipseIn: CGRect(x: marker.x - 9, y: marker.y - 9, width: 18, height: 18)), with: .color(AppPalette.sand))
        c.fill(Path(ellipseIn: CGRect(x: marker.x - 3, y: marker.y - 3, width: 6, height: 6)), with: .color(AppPalette.ink))
    }
}

struct EditorialHeading: View {
    let number: String
    let title: String
    private var isPageHeading: Bool { number.first?.isNumber == true }
    var body: some View {
        if isPageHeading {
            HStack(alignment: .center, spacing: 0) {
                VStack(alignment: .leading, spacing: 9) {
                    Text(number.split(separator: "/").last.map(String.init)?.trimmingCharacters(in: .whitespaces) ?? number)
                        .font(AppType.label(10)).tracking(1.5).foregroundStyle(AppPalette.accent)
                    Text(title).font(AppType.heading(29)).lineSpacing(-2)
                        .fixedSize(horizontal: false, vertical: true)
                }.frame(maxWidth: .infinity, alignment: .leading)
                FieldSketch(kind: title == "Evacuation" ? .route : title.lowercased().contains("assessment") ? .camera : .checklist).frame(width: 120, height: 126)
                    .rotationEffect(.degrees(-5)).padding(.trailing, -12)
            }.foregroundStyle(AppPalette.ink).padding(18)
                .background(AppPalette.accentSurface.opacity(0.65), in: RoundedRectangle(cornerRadius: 18))
        } else {
            VStack(alignment: .leading, spacing: 7) {
                Text(number).font(AppType.label(10)).tracking(1.4).foregroundStyle(AppPalette.accent)
                Text(title).font(AppType.heading(23))
            }
        }
    }
}

struct EditorialToggle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Spacer()
                Text(configuration.isOn ? "ON" : "OFF").font(.system(.caption, design: .monospaced).bold())
                    .padding(8).foregroundStyle(configuration.isOn ? AppPalette.paper : AppPalette.ink)
                    .background(configuration.isOn ? AppPalette.ink : AppPalette.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(AppPalette.accent.opacity(0.4), lineWidth: AppPalette.rule))
            }.foregroundStyle(AppPalette.ink).padding(.vertical, 8)
        }.buttonStyle(.plain).accessibilityValue(configuration.isOn ? "On" : "Off")
    }
}

struct ContentView: View {
    init() {
        let paper = UIColor(AppPalette.paper)
        let ink = UIColor(AppPalette.ink)
        let navigation = UINavigationBarAppearance()
        navigation.configureWithOpaqueBackground(); navigation.backgroundColor = paper
        navigation.titleTextAttributes = [.font: UIFont(name: "AvenirNext-DemiBold", size: 18)!, .foregroundColor: ink]
        navigation.largeTitleTextAttributes = [.font: UIFont(name: "AvenirNext-Bold", size: 32)!, .foregroundColor: ink]
        navigation.shadowColor = UIColor(AppPalette.accent.opacity(0.18))
        UINavigationBar.appearance().standardAppearance = navigation
        UINavigationBar.appearance().scrollEdgeAppearance = navigation
        let tabs = UITabBarAppearance(); tabs.configureWithOpaqueBackground(); tabs.backgroundColor = paper; tabs.shadowColor = UIColor(AppPalette.accent.opacity(0.18))
        tabs.stackedLayoutAppearance.normal.iconColor = ink
        tabs.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: ink]
        tabs.stackedLayoutAppearance.selected.iconColor = UIColor(AppPalette.accent)
        tabs.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: ink, .font: UIFont.monospacedSystemFont(ofSize: 10, weight: .bold)]
        UITabBar.appearance().standardAppearance = tabs; UITabBar.appearance().scrollEdgeAppearance = tabs
    }
    @State private var selectedTab = 0
    #if DEBUG
    @State private var inspectVehicles = false
    #endif
    var body: some View {
        TabView(selection: $selectedTab) {
            // Tab 1: Live flood map
            FloodAlertMapView(onOpenAssessment: { selectedTab = 1 }, onOpenRoutes: { selectedTab = 2 }, onOpenRecovery: { selectedTab = 3 })
                .tag(0)
                .tabItem {
                    Label("Overview", systemImage: "house")
                }

            // Tab 2: Photo assessment (new core AI feature)
            AIFloodDamageView()
                .tag(1)
                .tabItem {
                    Label("Assess", systemImage: "camera.viewfinder")
                }

            // Tab 3: Evacuation routing
            EvacuationRoutingView()
                .tag(2)
                .tabItem {
                    Label("Routes", systemImage: "arrow.triangle.turn.up.right.diamond")
                }

            // Tab 4: Recovery toolkit + gamification
            RecoveryToolkitView()
                .tag(3)
                .tabItem {
                    Label("Recovery", systemImage: "checklist")
                }

            // Tab 5: More (advisor, financial aid, resources, settings)
            MoreView()
                .tag(4)
                .tabItem {
                    Label("Help", systemImage: "lifepreserver")
                }
        }
        .tint(AppPalette.accent)
        .accentColor(AppPalette.accent)
        .foregroundStyle(AppPalette.ink)
        .font(AppType.body())
        .preferredColorScheme(.light)
        #if DEBUG
        .onAppear {
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("-inspect-evacuation") { selectedTab = 2 }
            if arguments.contains("-inspect-toolkit") { selectedTab = 3 }
            if arguments.contains("-inspect-settings") { selectedTab = 4 }
            inspectVehicles = arguments.contains("-inspect-vehicles")
        }
        .sheet(isPresented: $inspectVehicles) { CarEvacuationSimulationView() }
        #endif
    }
}

#Preview {
    ContentView()
}

// Companion line drawings for the tools, using the same ink and paper as the landscape.
struct FieldSketch: View {
    enum Kind { case camera, checklist, route, conversation }
    let kind: Kind
    var body: some View {
        Canvas { context, size in
            var c = context
            let scale = min(size.width, size.height) / 100
            c.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 100 * scale) / 2)
            c.scaleBy(x: scale, y: scale)
            let ink = AppPalette.accent
            func line(_ points: [CGPoint], width: CGFloat = 2) {
                guard let first = points.first else { return }
                var p = Path(); p.move(to: first); for point in points.dropFirst() { p.addLine(to: point) }
                c.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            func box(_ rect: CGRect, radius: CGFloat = 5) {
                let p = Path(roundedRect: rect, cornerRadius: radius)
                c.fill(p, with: .color(AppPalette.surface)); c.stroke(p, with: .color(ink), lineWidth: 2)
            }
            // A ground line makes each drawing feel placed rather than floated.
            var ground = Path(); ground.move(to: CGPoint(x: 9, y: 87)); ground.addQuadCurve(to: CGPoint(x: 92, y: 87), control: CGPoint(x: 53, y: 82))
            c.stroke(ground, with: .color(ink.opacity(0.22)), lineWidth: 1)
            switch kind {
            case .camera:
                box(CGRect(x: 12, y: 31, width: 76, height: 49), radius: 8)
                line([CGPoint(x: 28, y: 31), CGPoint(x: 34, y: 21), CGPoint(x: 58, y: 21), CGPoint(x: 64, y: 31)])
                let lens = Path(ellipseIn: CGRect(x: 34, y: 40, width: 31, height: 31))
                c.fill(lens, with: .color(AppPalette.accentSurface)); c.stroke(lens, with: .color(ink), lineWidth: 2)
                c.stroke(Path(ellipseIn: CGRect(x: 40, y: 46, width: 19, height: 19)), with: .color(ink.opacity(0.45)), lineWidth: 1)
                c.fill(Path(ellipseIn: CGRect(x: 74, y: 39, width: 5, height: 5)), with: .color(AppPalette.sand))
                line([CGPoint(x: 7, y: 23), CGPoint(x: 13, y: 26)], width: 1)
                line([CGPoint(x: 17, y: 13), CGPoint(x: 19, y: 20)], width: 1)
            case .checklist:
                box(CGRect(x: 22, y: 15, width: 57, height: 69), radius: 5)
                box(CGRect(x: 38, y: 10, width: 25, height: 12), radius: 3)
                for i in 0..<3 {
                    let y: CGFloat = 35 + CGFloat(i) * 16
                    line([CGPoint(x: 31, y: y), CGPoint(x: 35, y: y + 4), CGPoint(x: 42, y: y - 5)])
                    line([CGPoint(x: 50, y: y), CGPoint(x: 69, y: y)], width: 1.5)
                }
                line([CGPoint(x: 83, y: 55), CGPoint(x: 87, y: 48), CGPoint(x: 92, y: 51), CGPoint(x: 87, y: 72), CGPoint(x: 82, y: 77), CGPoint(x: 83, y: 55)], width: 1.5)
            case .route:
                var road = Path(); road.move(to: CGPoint(x: 19, y: 72)); road.addCurve(to: CGPoint(x: 76, y: 27), control1: CGPoint(x: 80, y: 83), control2: CGPoint(x: 14, y: 23))
                c.stroke(road, with: .color(ink.opacity(0.3)), lineWidth: 11)
                c.stroke(road, with: .color(AppPalette.surface), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 5]))
                for point in [CGPoint(x: 19, y: 72), CGPoint(x: 76, y: 27)] {
                    c.fill(Path(ellipseIn: CGRect(x: point.x - 7, y: point.y - 7, width: 14, height: 14)), with: .color(AppPalette.sand))
                    c.stroke(Path(ellipseIn: CGRect(x: point.x - 7, y: point.y - 7, width: 14, height: 14)), with: .color(ink), lineWidth: 1.5)
                }
                line([CGPoint(x: 15, y: 41), CGPoint(x: 15, y: 29), CGPoint(x: 25, y: 20), CGPoint(x: 36, y: 29), CGPoint(x: 36, y: 41)], width: 1.5)
                line([CGPoint(x: 73, y: 72), CGPoint(x: 73, y: 54), CGPoint(x: 64, y: 65), CGPoint(x: 82, y: 65)], width: 1.5)
            case .conversation:
                box(CGRect(x: 12, y: 20, width: 55, height: 38), radius: 9)
                line([CGPoint(x: 23, y: 58), CGPoint(x: 20, y: 68), CGPoint(x: 36, y: 58)], width: 1.5)
                box(CGRect(x: 42, y: 47, width: 46, height: 29), radius: 8)
                line([CGPoint(x: 74, y: 76), CGPoint(x: 81, y: 83), CGPoint(x: 79, y: 74)], width: 1.5)
                for x: CGFloat in [26, 38, 50] { c.fill(Path(ellipseIn: CGRect(x: x, y: 36, width: 4, height: 4)), with: .color(ink)) }
                line([CGPoint(x: 52, y: 58), CGPoint(x: 77, y: 58)], width: 1.2)
                line([CGPoint(x: 52, y: 65), CGPoint(x: 68, y: 65)], width: 1.2)
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
