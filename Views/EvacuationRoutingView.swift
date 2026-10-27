//
//  EvacuationRoutingView.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/13/25.
//

import SwiftUI
import MapKit
import CoreLocation
import SceneKit

// MARK: - Simple map annotation helper
struct AnnotationPin: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
    let label: String
}

// MARK: - Evacuation Route Model
struct EvacuationRoute: Identifiable {
    let id = UUID()
    let destination: CLLocationCoordinate2D
    let destinationName: String
    let estimatedTime: TimeInterval
    let distance: CLLocationDistance
    let elevationGain: Double
    let floodRisk: FloodRiskLevel
    let instructions: [RouteInstruction]
    let alternativeRoutes: [EvacuationRoute]
    
    var formattedTime: String {
        let hours = Int(estimatedTime) / 3600
        let minutes = Int(estimatedTime) % 3600 / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
    
    var formattedDistance: String {
        let miles = distance * 0.000621371
        return String(format: "%.1f mi", miles)
    }
}

struct RouteInstruction: Identifiable {
    let id = UUID()
    let step: Int
    let instruction: String
    let distance: CLLocationDistance
    let estimatedTime: TimeInterval
    let elevation: Double
    let floodRisk: FloodRiskLevel
    let isCritical: Bool
}

enum FloodRiskLevel: String, CaseIterable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"
    case extreme = "Extreme"
    
    var color: Color {
        switch self {
        case .low: return .green
        case .medium: return .yellow
        case .high: return .orange
        case .extreme: return .red
        }
    }
}

// MARK: - Evacuation Center Model
struct EvacuationCenter {
    let name: String
    let coordinate: CLLocationCoordinate2D
    let capacity: Int
    let hasMedical: Bool
    let hasFood: Bool
    let hasShelter: Bool
}

// MARK: - Evacuation Routing Service
class EvacuationRoutingService: ObservableObject {
    static let shared = EvacuationRoutingService()
    
    @Published var currentRoute: EvacuationRoute?
    @Published var isCalculating = false
    @Published var errorMessage: String?
    
    private let floodDataManager = FloodDataManager()
    private let locationService = LocationService.shared
    
    // Reference facilities only. Availability, capacity and services are not verified.
    private let evacuationCenters = [
        // Address verified against Duval County Public Schools; coordinate resolved with Apple Maps.
        // A planning reference, not a claim that this facility is currently an open shelter.
        EvacuationCenter(name: "Atlantic Coast High School · reference only",
            coordinate: CLLocationCoordinate2D(latitude: 30.2027303, longitude: -81.5063345),
            capacity: 0, hasMedical: false, hasFood: false, hasShelter: false),
        // Houston area centers
        EvacuationCenter(
            name: "George R. Brown Convention Center",
            coordinate: CLLocationCoordinate2D(latitude: 29.7604, longitude: -95.3698),
            capacity: 5000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        EvacuationCenter(
            name: "NRG Stadium",
            coordinate: CLLocationCoordinate2D(latitude: 29.6847, longitude: -95.4107),
            capacity: 8000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        EvacuationCenter(
            name: "Toyota Center",
            coordinate: CLLocationCoordinate2D(latitude: 29.7508, longitude: -95.3621),
            capacity: 18000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        EvacuationCenter(
            name: "Minute Maid Park",
            coordinate: CLLocationCoordinate2D(latitude: 29.7572, longitude: -95.3559),
            capacity: 41000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        EvacuationCenter(
            name: "Houston Community College",
            coordinate: CLLocationCoordinate2D(latitude: 29.7200, longitude: -95.3500),
            capacity: 3000,
            hasMedical: false,
            hasFood: true,
            hasShelter: true
        ),
        // Dallas area centers
        EvacuationCenter(
            name: "Dallas Convention Center",
            coordinate: CLLocationCoordinate2D(latitude: 32.7767, longitude: -96.7970),
            capacity: 15000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        EvacuationCenter(
            name: "American Airlines Center",
            coordinate: CLLocationCoordinate2D(latitude: 32.7905, longitude: -96.8103),
            capacity: 20000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        // Austin area centers
        EvacuationCenter(
            name: "Austin Convention Center",
            coordinate: CLLocationCoordinate2D(latitude: 30.2672, longitude: -97.7431),
            capacity: 12000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        EvacuationCenter(
            name: "Frank Erwin Center",
            coordinate: CLLocationCoordinate2D(latitude: 30.2849, longitude: -97.7341),
            capacity: 17000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        // San Antonio area centers
        EvacuationCenter(
            name: "Henry B. Gonzalez Convention Center",
            coordinate: CLLocationCoordinate2D(latitude: 29.4241, longitude: -98.4936),
            capacity: 10000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        ),
        EvacuationCenter(
            name: "AT&T Center",
            coordinate: CLLocationCoordinate2D(latitude: 29.4274, longitude: -98.4375),
            capacity: 18000,
            hasMedical: true,
            hasFood: true,
            hasShelter: true
        )
    ]
    
    private init() {}
    
    // MARK: - Main Routing Function
    func calculateEvacuationRoute(from startLocation: CLLocationCoordinate2D, completion: @escaping (EvacuationRoute?) -> Void) {
        isCalculating = true
        currentRoute = nil
        errorMessage = nil
        
        guard let bestCenter = findBestEvacuationCenter(from: startLocation) else {
            isCalculating = false
            currentRoute = nil
            errorMessage = "No listed reference facility is within 50 miles. Check your local emergency authority for an open evacuation shelter."
            completion(nil)
            return
        }
        floodDataManager.updateUserLocation(CLLocation(latitude: startLocation.latitude, longitude: startLocation.longitude))
        floodDataManager.fetchFloodData { available in
            guard available else {
                self.isCalculating = false
                self.errorMessage = "Current flood alerts could not be loaded. Please try again."
                completion(nil)
                return
            }
            guard !self.floodDataManager.pointWarningPresent else {
                self.isCalculating = false
                self.errorMessage = "An official flood warning affects this location. Follow JaxReady or your local emergency authority for evacuation instructions."
                completion(nil)
                return
            }
            self.calculateRouteWithFloodAvoidance(from: startLocation, to: bestCenter.coordinate) { route in
                DispatchQueue.main.async {
                    self.isCalculating = false
                    self.currentRoute = route.map { EvacuationRoute(destination: $0.destination, destinationName: bestCenter.name, estimatedTime: $0.estimatedTime, distance: $0.distance, elevationGain: $0.elevationGain, floodRisk: $0.floodRisk, instructions: $0.instructions, alternativeRoutes: $0.alternativeRoutes) }
                    completion(self.currentRoute)
                }
            }
        }
    }

    private func findBestEvacuationCenter(from location: CLLocationCoordinate2D) -> EvacuationCenter? {
        let origin = CLLocation(latitude: location.latitude, longitude: location.longitude)
        return evacuationCenters.filter {
            origin.distance(from: CLLocation(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)) <= 80_467
        }.min {
            origin.distance(from: CLLocation(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)) < origin.distance(from: CLLocation(latitude: $1.coordinate.latitude, longitude: $1.coordinate.longitude))
        }
    }

    private func calculateRouteWithFloodAvoidance(from start: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D, completion: @escaping (EvacuationRoute?) -> Void) {
        // Create MKDirections request
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination))
        request.transportType = .automobile
        request.requestsAlternateRoutes = true
        
        let directions = MKDirections(request: request)
        
        directions.calculate { response, error in
            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = "Routing error: \(error.localizedDescription)"
                    completion(nil)
                }
                return
            }
            
            guard let response = response,
                  let route = response.routes.filter({ $0.polyline.pointCount > 1 && self.assessOverallFloodRisk($0) == .low }).min(by: { $0.expectedTravelTime < $1.expectedTravelTime }) else {
                DispatchQueue.main.async {
                    self.errorMessage = "No route without a detected alert overlap is available. Follow local evacuation instructions."
                    completion(nil)
                }
                return
            }
            
            // Analyze route for flood risk
            let evacuationRoute = self.analyzeRouteForFloodRisk(route, destination: destination)
            completion(evacuationRoute)
        }
    }
    
    private func analyzeRouteForFloodRisk(_ route: MKRoute, destination: CLLocationCoordinate2D) -> EvacuationRoute {
        let instructions = route.steps.filter { !$0.instructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.enumerated().map { index, step in
            let elevation = getElevationAtCoordinate(step.polyline.coordinate)
            let floodRisk = assessFloodRisk(at: step.polyline.coordinate)
            
            // Enhance instructions with flood-specific guidance
            var enhancedInstruction = step.instructions
            if floodRisk == .extreme || floodRisk == .high {
                enhancedInstruction += " ⚠️ HIGH FLOOD RISK - Do not enter floodwater"
            } else if floodRisk == .medium {
                enhancedInstruction += " ⚠️ Moderate flood risk - Stay alert"
            }
            
            return RouteInstruction(
                step: index + 1,
                instruction: enhancedInstruction,
                distance: step.distance,
                estimatedTime: route.distance > 0 ? route.expectedTravelTime * step.distance / route.distance : 0,
                elevation: elevation,
                floodRisk: floodRisk,
                isCritical: floodRisk == .extreme || floodRisk == .high
            )
        }
        
        let totalElevationGain = calculateTotalElevationGain(route)
        let overallFloodRisk = assessOverallFloodRisk(route)
        
        return EvacuationRoute(
            destination: destination,
            destinationName: "Evacuation Center",
            estimatedTime: route.expectedTravelTime,
            distance: route.distance,
            elevationGain: totalElevationGain,
            floodRisk: overallFloodRisk,
            instructions: instructions,
            alternativeRoutes: []
        )
    }
    
    private func getElevationAtCoordinate(_ coordinate: CLLocationCoordinate2D) -> Double {
        // MapKit directions do not provide elevation. Never synthesize terrain data.
        return 0
    }

    private func assessFloodRisk(at coordinate: CLLocationCoordinate2D) -> FloodRiskLevel {
        // Check if coordinate is in any active flood zones
        let activeFloods = floodDataManager.alerts
        
        for flood in activeFloods {
            let floodLocation = CLLocation(latitude: flood.center.latitude, longitude: flood.center.longitude)
            let pointLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            let distance = floodLocation.distance(from: pointLocation)
            
            if distance <= flood.radius {
                switch flood.severity {
                case 3: return .extreme
                case 2: return .high
                case 1: return .medium
                default: return .low
                }
            }
        }
        
        return .low
    }
    
    private func calculateTotalElevationGain(_ route: MKRoute) -> Double {
        return 0 // Elevation is unavailable from this data source.
    }

    private func assessOverallFloodRisk(_ route: MKRoute) -> FloodRiskLevel {
        let samplePoints = samplePointsAlongRoute(route, count: 10)
        let risks = samplePoints.map { assessFloodRisk(at: $0) }
        
        if risks.contains(.extreme) { return .extreme }
        if risks.contains(.high) { return .high }
        if risks.contains(.medium) { return .medium }
        return .low
    }
    
    private func samplePointsAlongRoute(_ route: MKRoute, count: Int) -> [CLLocationCoordinate2D] {
        let polyline = route.polyline
        guard polyline.pointCount > 0 else { return [] }
        // Sample every segment at <=100 m intervals, including both endpoints.
        let vertices = polyline.points()
        var samples = [vertices[0].coordinate]
        guard polyline.pointCount > 1 else { return samples }
        for i in 1..<polyline.pointCount {
            let a = vertices[i - 1], b = vertices[i]
            let steps = max(1, Int(ceil(a.distance(to: b) / 100)))
            for j in 1...steps {
                let t = Double(j) / Double(steps)
                samples.append(MKMapPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t).coordinate)
            }
        }
        return samples
    }

}

struct EvacuationRoutingView: View {
    @Environment(\.openURL) private var openURL
    @StateObject private var routingService = EvacuationRoutingService.shared
    @StateObject private var locationService = LocationService.shared
    @State private var showingRouteDetail = false
    @State private var selectedRoute: EvacuationRoute?
    @State private var showingCarSimulation = false
    @State private var showingRouteResearch = false
    @State private var aiReasoning: String = ""
    @State private var isGeneratingReasoning = false
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 30.3037, longitude: -81.6546),
        span: MKCoordinateSpan(latitudeDelta: 0.3, longitudeDelta: 0.3)
    )

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if routingService.isCalculating {
                    // Loading State
                    VStack(spacing: 20) {
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(AppPalette.paper)
                                .frame(width: 100, height: 100)
                            ProgressView()
                                .scaleEffect(1.4)
                                .tint(AppPalette.accent)
                        }
                        Text("Checking available routes...")
                            .font(.system(.title3, design: .default))
                            .fontWeight(.semibold)
                        Text("Loading flood alerts and driving directions")
                            .font(.system(.subheadline, design: .default))
                            .foregroundColor(AppPalette.ink)
                            .multilineTextAlignment(.leading)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                } else if let route = routingService.currentRoute {
                    // Route Display
                    ScrollView {
                        VStack(spacing: 16) {
                            // Mini map preview of the destination
                            routeMapPreview(route)

                            // AI reasoning card
                            aiReasoningCard(route)

                            // Route Summary Card
                            routeSummaryCard(route)

                            // Route Instructions
                            routeInstructionsCard(route)

                            // Safety Information
                            safetyInfoCard(route)

                            // Action Buttons + recalculate
                            actionButtons(route)

                            Button(action: { calculateRoute() }) {
                                HStack {
                                    Image(systemName: "arrow.clockwise")
                                    Text("Recalculate Route")
                                }
                                .font(.system(.subheadline, design: .default))
                                .foregroundColor(AppPalette.accent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(AppPalette.paper)
                                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                            }
                        }
                        .padding()
                    }

                } else {
                    // Empty state · prominent CTA
                    ScrollView {
                        VStack(spacing: 28) {
                            EditorialHeading(number: "02 / ROUTE PLANNING", title: "Evacuation")
                                .padding(.horizontal, 20)
                                .padding(.top, 20)

                            VStack(spacing: 10) {
                                Text("Compare driving routes against current flood alerts. Jacksonville planning uses a reference facility, not a confirmed open shelter. Check JaxReady for current shelter openings and evacuation instructions.")
                                    .font(.system(.subheadline, design: .default))
                                    .foregroundColor(AppPalette.ink)
                                    .multilineTextAlignment(.leading)
                                    .padding(.horizontal, 24)
                            }

                            HStack(alignment: .top, spacing: 12) {
                                routeFeature("Check the way", caption: "Flood alerts + alternate routes", icon: "point.topleft.down.to.point.bottomright.curvepath", color: AppPalette.accentSurface)
                                routeFeature("Know the limits", caption: "Check JaxReady for open shelters", icon: "mappin.and.ellipse", color: AppPalette.sand.opacity(0.23))
                            }.padding(.horizontal, 20)

                            Link("JaxReady: current evacuation information", destination: URL(string: "https://www.jaxready.com/")!)
                                .font(AppType.label(13)).padding(.horizontal, 20)
                            // Big CTA button
                            Button(action: { calculateRoute() }) {
                                HStack(spacing: 12) {
                                    Image(systemName: "location.north.fill")
                                        .font(.system(.title3, design: .default))
                                    Text("Check a route")
                                        .font(.system(.headline, design: .default))
                                }
                                .foregroundColor(AppPalette.paper)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(
                                    AppPalette.accent
                                )
                                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                                
                            }
                            .padding(.horizontal, 20)

                            Button { showingRouteResearch = true } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "point.3.connected.trianglepath.dotted").font(.system(size: 25))
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text("Compare route options").font(AppType.label(16))
                                        Text("See how conditions affect a route choice").font(AppType.body(12))
                                    }
                                    Spacer(); Image(systemName: "arrow.up.right")
                                }.foregroundStyle(AppPalette.ink).padding(16)
                                    .background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 14))
                            }.buttonStyle(.plain).padding(.horizontal, 20)
                            // 3D simulation secondary option
                            Button(action: { showingCarSimulation = true }) {
                                HStack {
                                    Image(systemName: "car.2.fill")
                                    Text("See vehicles in floodwater")
                                }
                                .font(.system(.subheadline, design: .default))
                                .foregroundColor(AppPalette.ink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(AppPalette.paper)
                                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 40)
                        }
                    }
                }
            }
            .background(AppPalette.paper)
            .navigationTitle("Evacuation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button { showingCarSimulation = true } label: { Image(systemName: "car.fill") }.accessibilityLabel("Open vehicle flood view") }
        }
        .alert("Route unavailable", isPresented: Binding(get: { routingService.errorMessage != nil }, set: { if !$0 { routingService.errorMessage = nil } })) {
            Button("Open JaxReady") { openURL(URL(string: "https://www.jaxready.com/")!); routingService.errorMessage = nil }
            Button("Close", role: .cancel) { routingService.errorMessage = nil }
        } message: { Text(routingService.errorMessage ?? "") }
        .sheet(isPresented: $showingRouteDetail) {
            if let route = selectedRoute {
                RouteDetailView(route: route)
            }
        }
        .sheet(isPresented: $showingRouteResearch) { RouteResearchLabView() }
        .sheet(isPresented: $showingCarSimulation) {
            CarEvacuationSimulationView()
        }
    }

    private func routeFeature(_ title: String, caption: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).font(.system(size: 25)).foregroundStyle(AppPalette.accent).frame(height: 34)
            Text(title).font(AppType.label(14))
            Text(caption).font(AppType.body(12)).foregroundStyle(AppPalette.ink.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, minHeight: 135, alignment: .topLeading).padding(16)
            .background(color, in: RoundedRectangle(cornerRadius: 15))
    }

    // MARK: - AI Feature Pill

    private func aiFeaturePill(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(.subheadline, design: .default))
                .foregroundColor(AppPalette.accent)
                .frame(width: 28)
            Text(text)
                .font(.system(.subheadline, design: .default))
                .foregroundColor(AppPalette.ink)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - Route Map Preview

    private func routeMapPreview(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Route Map Preview", systemImage: "map")
                .font(.system(.headline, design: .default))

            Map(coordinateRegion: .constant(MKCoordinateRegion(
                center: route.destination,
                span: MKCoordinateSpan(latitudeDelta: 0.25, longitudeDelta: 0.25)
            )), annotationItems: [AnnotationPin(coordinate: route.destination, label: route.destinationName)]) { pin in
                MapAnnotation(coordinate: pin.coordinate) {
                    VStack(spacing: 2) {
                        Image(systemName: "building.2.fill")
                            .foregroundColor(AppPalette.paper)
                            .padding(8)
                            .background(AppPalette.ink)
                            .clipShape(Circle())
                        Text(pin.label)
                            .font(.system(.caption2, design: .monospaced))
                            .fontWeight(.semibold)
                            .padding(.horizontal, 4)
                            .background(AppPalette.paper)
                            .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                    }
                }
            }
            .frame(height: 180)
            .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            .allowsHitTesting(false)
        }
        .padding(16)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    // MARK: - AI Reasoning Card

    private func aiReasoningCard(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "brain")
                    .font(.system(.title3, design: .default))
                    .foregroundColor(AppPalette.paper)
                    .padding(9)
                    .background(AppPalette.accent)
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text("Route Assessment")
                        .font(.system(.headline, design: .default))
                    Text("About this route")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                }
                Spacer()
                if isGeneratingReasoning {
                    ProgressView().scaleEffect(0.8)
                }
            }

            if aiReasoning.isEmpty && !isGeneratingReasoning {
                Button(action: { generateAIReasoning(for: route) }) {
                    HStack {
                        Image(systemName: "wand.and.stars")
                        Text("Explain Why This Route")
                    }
                    .font(.system(.subheadline, design: .default))
                    .foregroundColor(AppPalette.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                }
            } else if !aiReasoning.isEmpty {
                Text(aiReasoning)
                    .font(.system(.subheadline, design: .default))
                    .foregroundColor(AppPalette.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Key stats that drove the decision
            HStack(spacing: 12) {
                routeStatBadge(
                    icon: "arrow.up.right",
                    label: "Elev. Gain",
                    value: "Unavailable",
                    color: .green
                )
                routeStatBadge(
                    icon: "exclamationmark.triangle.fill",
                    label: "Route Risk",
                    value: route.floodRisk.rawValue,
                    color: route.floodRisk.color
                )
                routeStatBadge(
                    icon: "clock.fill",
                    label: "ETA",
                    value: route.formattedTime,
                    color: .blue
                )
            }
        }
        .padding(16)
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
        .onAppear {
            if aiReasoning.isEmpty {
                generateAIReasoning(for: route)
            }
        }
    }

    private func routeStatBadge(icon: String, label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(.caption, design: .monospaced))
                .foregroundColor(color)
            Text(value)
                .font(.system(.caption, design: .monospaced))
                .fontWeight(.bold)
                .foregroundColor(AppPalette.ink)
            Text(label)
                .font(.system(.caption2, design: .monospaced))
                .foregroundColor(AppPalette.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.08))
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }

    private func generateAIReasoning(for route: EvacuationRoute) {
        isGeneratingReasoning = false
        aiReasoning = "Apple Maps provides these driving directions to a nearby reference facility. Alert screening uses approximate areas and may miss flooded roads. Shelter opening status, capacity and elevation are unavailable. Confirm current instructions with local officials before traveling."
    }

    // MARK: - View Components
    
    private func routeSummaryCard(_ route: EvacuationRoute) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Destination")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Text(route.destinationName)
                        .font(.system(.headline, design: .default))
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Flood Risk")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    HStack {
                        Circle()
                            .fill(route.floodRisk.color)
                            .frame(width: 8, height: 8)
                        Text(route.floodRisk.rawValue)
                            .font(.system(.subheadline, design: .default))
                            .fontWeight(.medium)
                    }
                }
            }
            
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Distance")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Text(route.formattedDistance)
                        .font(.system(.headline, design: .default))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Time")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Text(route.formattedTime)
                        .font(.system(.headline, design: .default))
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Elevation Gain")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                    Text("Unavailable")
                        .font(.system(.headline, design: .default))
                }
                
                Spacer()
            }
        }
        .padding()
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }
    
    private func routeInstructionsCard(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Route Instructions")
                .font(.system(.headline, design: .default))
                .padding(.horizontal)
            
            ForEach(Array(route.instructions.prefix(5).enumerated()), id: \.element.id) { index, instruction in
                HStack(alignment: .top, spacing: 12) {
                    // Step number
                    ZStack {
                        Circle()
                            .fill(instruction.isCritical ? AppPalette.ink : AppPalette.accent)
                            .frame(width: 24, height: 24)
                        Text("\(instruction.step)")
                            .font(.system(.caption, design: .monospaced))
                            .fontWeight(.semibold)
                            .foregroundColor(AppPalette.paper)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(instruction.instruction)
                            .font(.system(.subheadline, design: .default))
                        
                        HStack(spacing: 12) {
                            Text("\(instruction.distance * 0.000621371, specifier: "%.1f") mi")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(AppPalette.ink)
                            
                            Text("\(Int(instruction.estimatedTime / 60)) min")
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(AppPalette.ink)
                            
                            if instruction.isCritical {
                                HStack(spacing: 4) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.system(.caption, design: .monospaced))
                                    Text("High Risk")
                                        .font(.system(.caption, design: .monospaced))
                                        .fontWeight(.medium)
                                }
                                .foregroundColor(AppPalette.ink)
                            }
                        }
                    }
                    
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(instruction.isCritical ? AppPalette.ink : Color.clear)
                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }
            
            if route.instructions.count > 5 {
                Button("Show All Instructions") {
                    selectedRoute = route
                    showingRouteDetail = true
                }
                .font(.system(.subheadline, design: .default))
                .foregroundColor(AppPalette.accent)
                .padding(.horizontal)
            }
        }
    }
    
    private func safetyInfoCard(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Safety Information")
                .font(.system(.headline, design: .default))
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppPalette.ink)
                    Text("Alert screening cannot confirm road safety")
                        .font(.system(.subheadline, design: .default))
                }
                
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(AppPalette.ink)
                    Text("Elevation data unavailable")
                        .font(.system(.subheadline, design: .default))
                }
                
                HStack {
                    Image(systemName: route.floodRisk == .low ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(route.floodRisk == .low ? .green : .orange)
                    Text("Overall flood risk: \(route.floodRisk.rawValue)")
                        .font(.system(.subheadline, design: .default))
                }
                
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(AppPalette.accent)
                    Text("Estimated arrival: \(formatArrivalTime(route.estimatedTime))")
                        .font(.system(.subheadline, design: .default))
                }
            }
        }
        .padding()
        .background(AppPalette.paper)
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }
    
    private func actionButtons(_ route: EvacuationRoute) -> some View {
        VStack(spacing: 12) {
            Button(action: {
                openInMaps(route)
            }) {
                HStack {
                    Image(systemName: "map")
                    Text("Open in Maps")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppPalette.accent)
                .foregroundColor(AppPalette.paper)
                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }
            
            Button(action: {
                selectedRoute = route
                showingRouteDetail = true
            }) {
                HStack {
                    Image(systemName: "list.bullet")
                    Text("View Detailed Instructions")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(AppPalette.paper)
                .foregroundColor(AppPalette.ink)
                .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func calculateRoute() {
        guard let userLocation = locationService.userLocation else {
            routingService.errorMessage = "Location not available"
            return
        }
        
        routingService.calculateEvacuationRoute(from: userLocation.coordinate) { route in
            // Route calculated successfully
        }
    }
    
    private func openInMaps(_ route: EvacuationRoute) {
        let destination = MKMapItem(placemark: MKPlacemark(coordinate: route.destination))
        destination.name = route.destinationName
        destination.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }
    
    private func formatArrivalTime(_ estimatedTime: TimeInterval) -> String {
        let now = Date()
        let arrivalTime = now.addingTimeInterval(estimatedTime)
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: arrivalTime)
    }
}

// MARK: - Route Detail View
struct RouteDetailView: View {
    let route: EvacuationRoute
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section("All Instructions") {
                    ForEach(route.instructions) { instruction in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Step \(instruction.step)")
                                    .font(.system(.headline, design: .default))
                                Spacer()
                                if instruction.isCritical {
                                    Text("HIGH RISK")
                                        .font(.system(.caption, design: .monospaced))
                                        .fontWeight(.bold)
                                        .foregroundColor(AppPalette.paper)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(AppPalette.ink)
                                        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                                }
                            }
                            
                            Text(instruction.instruction)
                                .font(.system(.subheadline, design: .default))
                            
                            HStack {
                                Text("\(instruction.distance * 0.000621371, specifier: "%.1f") mi")
                                Text("•")
                                Text("\(Int(instruction.estimatedTime / 60)) min")
                                Text("•")
                                Text("Elevation unavailable")
                            }
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(AppPalette.ink)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Route Details")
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

struct CarEvacuationSimulationView: View {
    var body: some View { FloodLabView(vehicleMode: true, initialDepth: 0.5) }
}

struct FloodSafetyFactsView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Critical Flood Safety Facts")
                            .font(.system(.title2, design: .default))
                            .fontWeight(.bold)
                        
                        Text("Knowledge that could save your life")
                            .font(.system(.subheadline, design: .default))
                            .foregroundColor(AppPalette.ink)
                    }
                    
                    VStack(alignment: .leading, spacing: 16) {
                        FactCard(
                            title: "Turn Around, Don't Drown",
                            fact: "Just 6 inches of moving water can knock you down. 12 inches can carry away most cars. 18 inches can carry away large vehicles like SUVs and trucks.",
                            icon: "exclamationmark.triangle.fill",
                            color: .red
                        )
                        
                        FactCard(
                            title: "Engine Damage Risk",
                            fact: "Water entering your engine through the air intake can cause hydrostatic lock, requiring expensive engine replacement. Most cars' air intakes are 6-12 inches above ground.",
                            icon: "gear.badge.xmark",
                            color: .orange
                        )
                        
                        FactCard(
                            title: "Vehicle Buoyancy",
                            fact: "A typical car weighs about 3,000 pounds but can float in just 2 feet of water. Once floating, vehicles become uncontrollable and dangerous.",
                            icon: "water.waves",
                            color: .blue
                        )
                        
                        FactCard(
                            title: "Electrical System Failure",
                            fact: "Flood water can damage electrical systems, causing power steering, brakes, and airbags to fail. This happens even in shallow water.",
                            icon: "bolt.fill",
                            color: .yellow
                        )
                        
                        FactCard(
                            title: "Road Condition Unknown",
                            fact: "Flood waters can hide road damage, debris, and even wash away entire road sections. What looks safe may be deadly.",
                            icon: "road.lanes",
                            color: .purple
                        )
                        
                        FactCard(
                            title: "Emergency Response",
                            fact: "Rescue operations are dangerous for first responders. Don't make their job harder by driving into flood waters. Stay home or find higher ground.",
                            icon: "cross.fill",
                            color: .green
                        )
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("What to Do Instead")
                            .font(.system(.headline, design: .default))
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .top) {
                                Text("•")
                                    .fontWeight(.bold)
                                Text("Check weather alerts and road conditions before traveling")
                            }
                            
                            HStack(alignment: .top) {
                                Text("•")
                                    .fontWeight(.bold)
                                Text("Plan evacuation routes that avoid low-lying areas")
                            }
                            
                            HStack(alignment: .top) {
                                Text("•")
                                    .fontWeight(.bold)
                                Text("Keep emergency supplies in your vehicle")
                            }
                            
                            HStack(alignment: .top) {
                                Text("•")
                                    .fontWeight(.bold)
                                Text("If trapped, call 911 and get to the highest point possible")
                            }
                            
                            HStack(alignment: .top) {
                                Text("•")
                                    .fontWeight(.bold)
                                Text("Never attempt to walk through moving water")
                            }
                        }
                        .font(.system(.subheadline, design: .default))
                    }
                    .padding()
                    .background(AppPalette.paper)
                    .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
                }
                .padding()
            }
            .navigationTitle("Flood Safety Facts")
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

struct FactCard: View {
    let title: String
    let fact: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .font(.system(.title2, design: .default))
                
                Text(title)
                    .font(.system(.headline, design: .default))
                    .fontWeight(.semibold)
            }
            
            Text(fact)
                .font(.system(.subheadline, design: .default))
                .foregroundColor(AppPalette.ink)
        }
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(8)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppPalette.accent.opacity(0.3), lineWidth: AppPalette.rule))
    }
}

struct CarEvacuationSceneView: View {
    let floodHeight: Float
    let isAnimating: Bool
    var body: some View {
        FloodWorldView(depth: Double(floodHeight), vehicleMode: true, playing: isAnimating, cameraPreset: 0, showScale: true)
    }
}

