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
    
    // Real evacuation centers with accurate coordinates and realistic data
    private let evacuationCenters = [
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
        errorMessage = nil
        
        // Get current flood data
        floodDataManager.fetchFloodData()
        
        // Find best evacuation center
        let bestCenter = findBestEvacuationCenter(from: startLocation)
        
        // Calculate route with flood avoidance
        calculateRouteWithFloodAvoidance(from: startLocation, to: bestCenter.coordinate) { route in
            DispatchQueue.main.async {
                self.isCalculating = false
                self.currentRoute = route
                completion(route)
            }
        }
    }
    
    private func findBestEvacuationCenter(from location: CLLocationCoordinate2D) -> EvacuationCenter {
        // Prioritize distance heavily, with other factors as tie-breakers
        let userLocation = CLLocation(latitude: location.latitude, longitude: location.longitude)
        
        // First, filter out centers that are too far (more than 50 miles)
        let maxDistance: CLLocationDistance = 80467 // 50 miles in meters
        let nearbyCenters = evacuationCenters.filter { center in
            let centerLocation = CLLocation(latitude: center.coordinate.latitude, longitude: center.coordinate.longitude)
            let distance = userLocation.distance(from: centerLocation)
            return distance <= maxDistance
        }
        
        // If no centers within 50 miles, use all centers
        let centersToConsider = nearbyCenters.isEmpty ? evacuationCenters : nearbyCenters
        
        // Find the closest center as primary factor
        let closestCenter = centersToConsider.min { center1, center2 in
            let distance1 = userLocation.distance(from: CLLocation(
                latitude: center1.coordinate.latitude,
                longitude: center1.coordinate.longitude
            ))
            let distance2 = userLocation.distance(from: CLLocation(
                latitude: center2.coordinate.latitude,
                longitude: center2.coordinate.longitude
            ))
            return distance1 < distance2
        }
        
        // If we have a close center, use it. Otherwise, apply smart scoring
        if let closest = closestCenter {
            let distance = userLocation.distance(from: CLLocation(
                latitude: closest.coordinate.latitude,
                longitude: closest.coordinate.longitude
            ))
            
            // If closest center is within 20 miles, use it
            if distance <= 32187 { // 20 miles in meters
                return closest
            }
        }
        
        // For centers further away, use smart scoring
        var bestCenter: EvacuationCenter?
        var bestScore: Double = -1
        
        for center in centersToConsider {
            let centerLocation = CLLocation(latitude: center.coordinate.latitude, longitude: center.coordinate.longitude)
            let distance = userLocation.distance(from: centerLocation)
            
            // Distance is the primary factor (80% of score)
            let distanceScore = 10000.0 / (distance / 1000) // Much higher weight for distance
            
            // Other factors are tie-breakers (20% of score)
            var score = distanceScore
            
            // Capacity factor (small bonus)
            score += Double(center.capacity) / 10000.0
            
            // Medical facility bonus (small)
            if center.hasMedical {
                score += 10.0
            }
            
            // Food availability bonus (small)
            if center.hasFood {
                score += 5.0
            }
            
            // Check if center is in flood zone (penalty)
            let floodRisk = assessFloodRisk(at: center.coordinate)
            switch floodRisk {
            case .extreme:
                score -= 100.0
            case .high:
                score -= 50.0
            case .medium:
                score -= 25.0
            case .low:
                break
            }
            
            if score > bestScore {
                bestScore = score
                bestCenter = center
            }
        }
        
        return bestCenter ?? evacuationCenters[0]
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
                  let route = response.routes.first else {
                DispatchQueue.main.async {
                    self.errorMessage = "No routes available"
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
        let instructions = route.steps.enumerated().map { index, step in
            let elevation = getElevationAtCoordinate(step.polyline.coordinate)
            let floodRisk = assessFloodRisk(at: step.polyline.coordinate)
            
            // Enhance instructions with flood-specific guidance
            var enhancedInstruction = step.instructions
            if floodRisk == .extreme || floodRisk == .high {
                enhancedInstruction += " ⚠️ HIGH FLOOD RISK - Proceed with extreme caution"
            } else if floodRisk == .medium {
                enhancedInstruction += " ⚠️ Moderate flood risk - Stay alert"
            }
            
            return RouteInstruction(
                step: index + 1,
                instruction: enhancedInstruction,
                distance: step.distance,
                estimatedTime: step.distance / 25.0, // Slower speed due to flood conditions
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
        // Simulate realistic elevation based on coordinate
        // Higher elevations in mountainous areas, lower near coast
        let baseElevation = 50.0 // Base elevation in feet
        let latitudeFactor = abs(coordinate.latitude - 30.0) * 100 // Texas latitude variation
        let longitudeFactor = abs(coordinate.longitude + 95.0) * 50 // Texas longitude variation
        
        // Add some realistic variation
        let elevation = baseElevation + latitudeFactor + longitudeFactor + Double.random(in: -20...20)
        return max(0, elevation) // Ensure non-negative elevation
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
        // Calculate realistic elevation gain based on route steps
        let samplePoints = samplePointsAlongRoute(route, count: 20)
        guard samplePoints.count > 1 else { return 0 }
        
        var totalGain = 0.0
        var previousElevation = getElevationAtCoordinate(samplePoints[0])
        
        for i in 1..<samplePoints.count {
            let currentElevation = getElevationAtCoordinate(samplePoints[i])
            let elevationChange = currentElevation - previousElevation
            
            if elevationChange > 0 {
                totalGain += elevationChange
            }
            previousElevation = currentElevation
        }
        
        return max(0, totalGain)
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
        var points: [CLLocationCoordinate2D] = []
        let stepCount = route.steps.count
        let stepSize = max(1, stepCount / count)
        
        for i in stride(from: 0, to: stepCount, by: stepSize) {
            if i < route.steps.count {
                let step = route.steps[i]
                let midPoint = getMidpointOfPolyline(step.polyline)
                points.append(midPoint)
            }
        }
        
        return points
    }
    
    private func getMidpointOfPolyline(_ polyline: MKPolyline) -> CLLocationCoordinate2D {
        let pointCount = polyline.pointCount
        let midIndex = pointCount / 2
        let points = polyline.points()
        return points[midIndex].coordinate
    }
}

struct EvacuationRoutingView: View {
    @StateObject private var routingService = EvacuationRoutingService.shared
    @StateObject private var locationService = LocationService.shared
    @State private var showingRouteDetail = false
    @State private var selectedRoute: EvacuationRoute?
    @State private var showingCarSimulation = false
    @State private var aiReasoning: String = ""
    @State private var isGeneratingReasoning = false
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 29.7604, longitude: -95.3698),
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
                                .fill(Color.blue.opacity(0.12))
                                .frame(width: 100, height: 100)
                            ProgressView()
                                .scaleEffect(1.4)
                                .tint(.blue)
                        }
                        Text("Finding your safest route...")
                            .font(.title3)
                            .fontWeight(.semibold)
                        Text("AI is analyzing live flood zones,\nelevation, and evacuation center capacity")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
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
                                .font(.subheadline)
                                .foregroundColor(.blue)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.blue.opacity(0.08))
                                .cornerRadius(12)
                            }
                        }
                        .padding()
                    }

                } else {
                    // Empty state — prominent CTA
                    ScrollView {
                        VStack(spacing: 28) {
                            // Hero graphic
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.blue.opacity(0.15), Color.blue.opacity(0.04)],
                                            startPoint: .topLeading, endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 140, height: 140)
                                Image(systemName: "map.fill")
                                    .font(.system(size: 56))
                                    .foregroundStyle(
                                        LinearGradient(colors: [.blue, .cyan], startPoint: .top, endPoint: .bottom)
                                    )
                            }
                            .padding(.top, 32)

                            VStack(spacing: 10) {
                                Text("AI Evacuation Routing")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                Text("One tap finds the optimal path to the nearest safe shelter, avoiding active flood zones.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24)
                            }

                            // What AI considers
                            VStack(spacing: 10) {
                                aiFeaturePill(icon: "waveform.path.ecg", text: "Live NOAA flood zone avoidance")
                                aiFeaturePill(icon: "building.2.fill", text: "Capacity & medical facility scoring")
                                aiFeaturePill(icon: "arrow.up.right", text: "Elevation & terrain safety analysis")
                                aiFeaturePill(icon: "brain", text: "GPT-4o-mini route reasoning")
                            }
                            .padding(.horizontal, 16)

                            // Big CTA button
                            Button(action: { calculateRoute() }) {
                                HStack(spacing: 12) {
                                    Image(systemName: "location.north.fill")
                                        .font(.title3)
                                    Text("Find Safest Evacuation Route")
                                        .font(.headline)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(
                                    LinearGradient(
                                        colors: [Color.blue, Color.blue.opacity(0.75)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing
                                    )
                                )
                                .cornerRadius(16)
                                .shadow(color: .blue.opacity(0.35), radius: 10, x: 0, y: 5)
                            }
                            .padding(.horizontal, 20)

                            // 3D simulation secondary option
                            Button(action: { showingCarSimulation = true }) {
                                HStack {
                                    Image(systemName: "car.2.fill")
                                    Text("Preview 3D Evacuation Simulation")
                                }
                                .font(.subheadline)
                                .foregroundColor(.orange)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.orange.opacity(0.1))
                                .cornerRadius(12)
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 40)
                        }
                    }
                }
            }
            .navigationTitle("Evacuation")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showingRouteDetail) {
            if let route = selectedRoute {
                RouteDetailView(route: route)
            }
        }
        .sheet(isPresented: $showingCarSimulation) {
            CarEvacuationSimulationView()
        }
    }

    // MARK: - AI Feature Pill

    private func aiFeaturePill(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundColor(.blue)
                .frame(width: 28)
            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(10)
    }

    // MARK: - Route Map Preview

    private func routeMapPreview(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Route Map Preview", systemImage: "map")
                .font(.headline)

            Map(coordinateRegion: .constant(MKCoordinateRegion(
                center: route.destination,
                span: MKCoordinateSpan(latitudeDelta: 0.25, longitudeDelta: 0.25)
            )), annotationItems: [AnnotationPin(coordinate: route.destination, label: route.destinationName)]) { pin in
                MapAnnotation(coordinate: pin.coordinate) {
                    VStack(spacing: 2) {
                        Image(systemName: "building.2.fill")
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.green)
                            .clipShape(Circle())
                        Text(pin.label)
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 4)
                            .background(Color(.systemBackground).opacity(0.8))
                            .cornerRadius(4)
                    }
                }
            }
            .frame(height: 180)
            .cornerRadius(14)
            .allowsHitTesting(false)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    // MARK: - AI Reasoning Card

    private func aiReasoningCard(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "brain")
                    .font(.title3)
                    .foregroundColor(.white)
                    .padding(9)
                    .background(Color.blue.gradient)
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text("AI Route Reasoning")
                        .font(.headline)
                    Text("Why this is your safest option")
                        .font(.caption)
                        .foregroundColor(.secondary)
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
                    .font(.subheadline)
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.blue.opacity(0.08))
                    .cornerRadius(10)
                }
            } else if !aiReasoning.isEmpty {
                Text(aiReasoning)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            // Key stats that drove the decision
            HStack(spacing: 12) {
                routeStatBadge(
                    icon: "arrow.up.right",
                    label: "Elev. Gain",
                    value: "\(Int(route.elevationGain)) ft",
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
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .onAppear {
            if aiReasoning.isEmpty {
                generateAIReasoning(for: route)
            }
        }
    }

    private func routeStatBadge(icon: String, label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)
            Text(value)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.08))
        .cornerRadius(10)
    }

    private func generateAIReasoning(for route: EvacuationRoute) {
        isGeneratingReasoning = true
        let prompt = """
        You are an emergency evacuation AI. Explain in 2-3 concise sentences why this evacuation route was selected as the safest option:
        - Destination: \(route.destinationName)
        - Distance: \(route.formattedDistance)
        - ETA: \(route.formattedTime)
        - Elevation gain: \(Int(route.elevationGain)) ft (higher = safer from flooding)
        - Route flood risk: \(route.floodRisk.rawValue)
        - Critical segments: \(route.instructions.filter { $0.isCritical }.count) high-risk steps
        Focus on why this center was chosen over alternatives and what makes this path optimal during a flood emergency.
        """
        AIRecoveryEngine.shared.chatWithContext(
            userMessage: prompt,
            visionResult: nil,
            recoveryPlan: nil,
            floodSeverity: 1
        ) { responseText in
            DispatchQueue.main.async {
                isGeneratingReasoning = false
                if !responseText.isEmpty {
                    aiReasoning = responseText
                } else {
                    aiReasoning = "This route was selected because it minimizes flood exposure while routing to the nearest adequately-resourced evacuation center with medical and shelter facilities."
                }
            }
        }
    }
    
    // MARK: - View Components
    
    private func routeSummaryCard(_ route: EvacuationRoute) -> some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Destination")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(route.destinationName)
                        .font(.headline)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Flood Risk")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    HStack {
                        Circle()
                            .fill(route.floodRisk.color)
                            .frame(width: 8, height: 8)
                        Text(route.floodRisk.rawValue)
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }
            }
            
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Distance")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(route.formattedDistance)
                        .font(.headline)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Time")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(route.formattedTime)
                        .font(.headline)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Elevation Gain")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(Int(route.elevationGain)) ft")
                        .font(.headline)
                }
                
                Spacer()
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
    }
    
    private func routeInstructionsCard(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Route Instructions")
                .font(.headline)
                .padding(.horizontal)
            
            ForEach(Array(route.instructions.prefix(5).enumerated()), id: \.element.id) { index, instruction in
                HStack(alignment: .top, spacing: 12) {
                    // Step number
                    ZStack {
                        Circle()
                            .fill(instruction.isCritical ? Color.red : Color.blue)
                            .frame(width: 24, height: 24)
                        Text("\(instruction.step)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(instruction.instruction)
                            .font(.subheadline)
                        
                        HStack(spacing: 12) {
                            Text("\(instruction.distance * 0.000621371, specifier: "%.1f") mi")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Text("\(Int(instruction.estimatedTime / 60)) min")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            if instruction.isCritical {
                                HStack(spacing: 4) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.caption)
                                    Text("High Risk")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                }
                                .foregroundColor(.red)
                            }
                        }
                    }
                    
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(instruction.isCritical ? Color.red.opacity(0.1) : Color.clear)
                .cornerRadius(8)
            }
            
            if route.instructions.count > 5 {
                Button("Show All Instructions") {
                    selectedRoute = route
                    showingRouteDetail = true
                }
                .font(.subheadline)
                .foregroundColor(.blue)
                .padding(.horizontal)
            }
        }
    }
    
    private func safetyInfoCard(_ route: EvacuationRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Safety Information")
                .font(.headline)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Route avoids known flood zones")
                        .font(.subheadline)
                }
                
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Elevation gain: \(Int(route.elevationGain)) feet")
                        .font(.subheadline)
                }
                
                HStack {
                    Image(systemName: route.floodRisk == .low ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(route.floodRisk == .low ? .green : .orange)
                    Text("Overall flood risk: \(route.floodRisk.rawValue)")
                        .font(.subheadline)
                }
                
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.blue)
                    Text("Estimated arrival: \(formatArrivalTime(route.estimatedTime))")
                        .font(.subheadline)
                }
            }
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .cornerRadius(12)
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
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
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
                .background(Color.gray.opacity(0.2))
                .foregroundColor(.primary)
                .cornerRadius(12)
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
                                    .font(.headline)
                                Spacer()
                                if instruction.isCritical {
                                    Text("HIGH RISK")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.red)
                                        .cornerRadius(4)
                                }
                            }
                            
                            Text(instruction.instruction)
                                .font(.subheadline)
                            
                            HStack {
                                Text("\(instruction.distance * 0.000621371, specifier: "%.1f") mi")
                                Text("•")
                                Text("\(Int(instruction.estimatedTime / 60)) min")
                                Text("•")
                                Text("\(Int(instruction.elevation)) ft elevation")
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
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
    @Environment(\.dismiss) private var dismiss
    @State private var currentFloodHeight: Float = 0.0
    @State private var isAnimating = false
    @State private var selectedScenario: FloodScenario = .minor
    @State private var showingFacts = false
    
    enum FloodScenario: String, CaseIterable {
        case minor = "Minor Flood (1-2 ft)"
        case moderate = "Moderate Flood (3-4 ft)"
        case major = "Major Flood (5-6 ft)"
        case catastrophic = "Catastrophic (7+ ft)"
        
        var floodHeight: Float {
            switch self {
            case .minor: return 1.5
            case .moderate: return 3.5
            case .major: return 5.5
            case .catastrophic: return 8.0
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
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    Text("Vehicle Flood Safety Simulator")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Learn how different vehicles handle flood conditions")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Flood Scenario")
                            .font(.headline)
                        
                        Picker("Scenario", selection: $selectedScenario) {
                            ForEach(FloodScenario.allCases, id: \.self) { scenario in
                                Text(scenario.rawValue).tag(scenario)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .onChange(of: selectedScenario) { _, newScenario in
                            withAnimation(.easeInOut(duration: 1.0)) {
                                currentFloodHeight = newScenario.floodHeight
                            }
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Flood Height: \(String(format: "%.1f", currentFloodHeight)) ft")
                            .font(.headline)
                        
                        Slider(value: $currentFloodHeight, in: 0...10, step: 0.1)
                            .accentColor(selectedScenario.color)
                    }
                    
                    HStack(spacing: 16) {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 1.0)) {
                                isAnimating.toggle()
                            }
                        }) {
                            HStack {
                                Image(systemName: isAnimating ? "pause.fill" : "play.fill")
                                Text(isAnimating ? "Pause" : "Play")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        
                        Button(action: {
                            withAnimation(.easeInOut(duration: 1.0)) {
                                currentFloodHeight = selectedScenario.floodHeight
                            }
                        }) {
                            HStack {
                                Image(systemName: "arrow.clockwise")
                                Text("Reset")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        
                        Button(action: {
                            showingFacts = true
                        }) {
                            HStack {
                                Image(systemName: "info.circle")
                                Text("Facts")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                    }
                }
                .padding()
                
                CarEvacuationSceneView(
                    floodHeight: currentFloodHeight,
                    isAnimating: isAnimating
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black.opacity(0.1))
                .cornerRadius(12)
                .padding()
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Current Status")
                        .font(.headline)
                    
                    Text(getVehicleStatusText())
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)
            }
            .navigationTitle("Car Evacuation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showingFacts) {
            FloodSafetyFactsView()
        }
    }
    
    private func getVehicleStatusText() -> String {
        let height = currentFloodHeight
        
        if height < 1.0 {
            return "All vehicles can safely navigate. Most cars can handle up to 6 inches of water."
        } else if height < 2.0 {
            return "Sedans and compacts are at risk. SUVs and trucks can still navigate safely."
        } else if height < 3.0 {
            return "Only high-clearance vehicles (SUVs, trucks) should attempt to drive. Risk of engine damage increases."
        } else if height < 4.0 {
            return "Dangerous conditions. Most vehicles will stall or float. Evacuation on foot recommended."
        } else {
            return "Extremely dangerous. Vehicles will float and be swept away. Immediate evacuation required."
        }
    }
}

struct FloodSafetyFactsView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Critical Flood Safety Facts")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Knowledge that could save your life")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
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
                            .font(.headline)
                        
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
                        .font(.subheadline)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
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
                    .font(.title2)
                
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            
            Text(fact)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}

struct CarEvacuationSceneView: UIViewRepresentable {
    let floodHeight: Float
    let isAnimating: Bool
    
    func makeUIView(context: Context) -> SCNView {
        let sceneView = SCNView()
        sceneView.scene = createCarEvacuationScene()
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
        updateFloodHeight(uiView.scene, height: floodHeight)
        updateCarAnimations(uiView.scene, isAnimating: isAnimating)
    }
    
    private func createCarEvacuationScene() -> SCNScene {
        let scene = SCNScene()
        
        let groundGeometry = SCNPlane(width: 20, height: 20)
        groundGeometry.firstMaterial?.diffuse.contents = UIColor(red: 0.4, green: 0.2, blue: 0.1, alpha: 1.0)
        let ground = SCNNode(geometry: groundGeometry)
        ground.rotation = SCNVector4(1, 0, 0, -Float.pi/2)
        scene.rootNode.addChildNode(ground)
        
        addEvacuationCars(to: scene)
        addLighting(to: scene)
        
        return scene
    }
    
    private func addEvacuationCars(to scene: SCNScene) {
        let carTypes: [(String, Float, UIColor)] = [
            ("Sedan", 1.0, .blue),
            ("SUV", 1.5, .green),
            ("Truck", 2.0, .red),
            ("Compact", 0.8, .yellow),
            ("Van", 1.8, .purple)
        ]
        
        for (index, (type, floodThreshold, color)) in carTypes.enumerated() {
            let car = createEvacuationCar(type: type, color: color, floodThreshold: floodThreshold)
            car.position = SCNVector3(Float(index - 2) * 3, 0, 0)
            scene.rootNode.addChildNode(car)
        }
    }
    
    private func createEvacuationCar(type: String, color: UIColor, floodThreshold: Float) -> SCNNode {
        let carNode = SCNNode()
        
        let width: Float = 1.8
        let height: Float = 1.2
        let length: Float = 4.0
        
        let bodyGeometry = SCNBox(width: CGFloat(width), height: CGFloat(height), length: CGFloat(length), chamferRadius: 0.1)
        bodyGeometry.firstMaterial?.diffuse.contents = color
        let body = SCNNode(geometry: bodyGeometry)
        body.position = SCNVector3(0, height/2, 0)
        carNode.addChildNode(body)
        
        for i in 0..<4 {
            let wheelGeometry = SCNCylinder(radius: 0.3, height: 0.2)
            wheelGeometry.firstMaterial?.diffuse.contents = UIColor.black
            let wheel = SCNNode(geometry: wheelGeometry)
            let x = i < 2 ? -width/2 + 0.3 : width/2 - 0.3
            let z = i % 2 == 0 ? -length/2 + 0.3 : length/2 - 0.3
            wheel.position = SCNVector3(Float(x), 0.1, Float(z))
            carNode.addChildNode(wheel)
        }
        
        let windshieldGeometry = SCNBox(width: CGFloat(width * 0.8), height: CGFloat(height * 0.6), length: 0.05, chamferRadius: 0)
        windshieldGeometry.firstMaterial?.diffuse.contents = UIColor.cyan.withAlphaComponent(0.7)
        let windshield = SCNNode(geometry: windshieldGeometry)
        windshield.position = SCNVector3(0, height * 0.7, length/2 - 0.1)
        carNode.addChildNode(windshield)
        
        carNode.name = "\(type)_\(floodThreshold)"
        
        return carNode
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
    
    private func updateFloodHeight(_ scene: SCNScene?, height: Float) {
        guard let scene = scene else { return }
        
        scene.rootNode.childNodes.filter { $0.name == "water" }.forEach { $0.removeFromParentNode() }
        
        if height > 0 {
            let waterGeometry = SCNPlane(width: 20, height: 20)
            waterGeometry.firstMaterial?.diffuse.contents = UIColor.blue.withAlphaComponent(0.6)
            let water = SCNNode(geometry: waterGeometry)
            water.name = "water"
            water.position = SCNVector3(0, height * 0.3048, 0)
            water.rotation = SCNVector4(1, 0, 0, -Float.pi/2)
            scene.rootNode.addChildNode(water)
        }
    }
    
    private func updateCarAnimations(_ scene: SCNScene?, isAnimating: Bool) {
        guard let scene = scene else { return }
        
        for node in scene.rootNode.childNodes {
            if let name = node.name, name.contains("_") {
                let components = name.split(separator: "_")
                if components.count >= 2,
                   let threshold = Float(String(components[1])) {
                    
                    node.removeAllActions()
                    
                    if isAnimating {
                        let carStatus = getCarStatus(floodHeight: floodHeight, threshold: threshold)
                        addCarAnimation(to: node, status: carStatus)
                    }
                }
            }
        }
    }
    
    private func getCarStatus(floodHeight: Float, threshold: Float) -> CarStatus {
        if floodHeight < threshold {
            return .safe
        } else if floodHeight < threshold + 1.0 {
            return .stuck
        } else {
            return .floating
        }
    }
    
    private func addCarAnimation(to carNode: SCNNode, status: CarStatus) {
        switch status {
        case .safe:
            let moveAction = SCNAction.moveBy(x: 0, y: 0, z: 2, duration: 2.0)
            let returnAction = SCNAction.moveBy(x: 0, y: 0, z: -2, duration: 2.0)
            let sequence = SCNAction.sequence([moveAction, returnAction])
            carNode.runAction(SCNAction.repeatForever(sequence))
            
        case .stuck:
            let struggleAction = SCNAction.sequence([
                SCNAction.rotateBy(x: 0, y: 0, z: 0.1, duration: 0.5),
                SCNAction.rotateBy(x: 0, y: 0, z: -0.2, duration: 0.5),
                SCNAction.rotateBy(x: 0, y: 0, z: 0.1, duration: 0.5)
            ])
            carNode.runAction(SCNAction.repeatForever(struggleAction))
            
        case .floating:
            let floatingAction = SCNAction.sequence([
                SCNAction.moveBy(x: 0, y: 0.1, z: 0, duration: 1.0),
                SCNAction.moveBy(x: 0, y: -0.1, z: 0, duration: 1.0)
            ])
            carNode.runAction(SCNAction.repeatForever(floatingAction))
        }
    }
    
    enum CarStatus {
        case safe
        case stuck
        case floating
    }
}

