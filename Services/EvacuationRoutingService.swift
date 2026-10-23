//
//  EvacuationRoutingService.swift
//  ResilientRoots
//
//  Created by Avi Nautiyal on 7/13/25.
//

import Foundation
import MapKit
import CoreLocation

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

// MARK: - Evacuation Routing Service
class EvacuationRoutingService: ObservableObject {
    static let shared = EvacuationRoutingService()
    
    @Published var currentRoute: EvacuationRoute?
    @Published var isCalculating = false
    @Published var errorMessage: String?
    
    private let floodDataManager = FloodDataManager()
    private let locationService = LocationService.shared
    
    // Known evacuation centers in Texas
    private let evacuationCenters = [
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
        // Simple algorithm: find closest center with available capacity
        // In a real implementation, this would consider:
        // - Current capacity
        // - Flood risk to the center
        // - Road accessibility
        // - Available services
        
        let userLocation = CLLocation(latitude: location.latitude, longitude: location.longitude)
        
        return evacuationCenters.min { center1, center2 in
            let distance1 = userLocation.distance(from: CLLocation(
                latitude: center1.coordinate.latitude,
                longitude: center1.coordinate.longitude
            ))
            let distance2 = userLocation.distance(from: CLLocation(
                latitude: center2.coordinate.latitude,
                longitude: center2.coordinate.longitude
            ))
            return distance1 < distance2
        } ?? evacuationCenters[0]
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
            
            return RouteInstruction(
                step: index + 1,
                instruction: step.instructions,
                distance: step.distance,
                estimatedTime: step.expectedTravelTime,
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
            alternativeRoutes: [] // Would calculate alternatives in real implementation
        )
    }
    
    private func getElevationAtCoordinate(_ coordinate: CLLocationCoordinate2D) -> Double {
        // In a real implementation, this would query elevation data
        // For now, return a simulated elevation
        return Double.random(in: 10...100)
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
        // Simplified elevation calculation
        // In reality, you'd sample points along the route and calculate elevation changes
        return Double.random(in: 0...50)
    }
    
    private func assessOverallFloodRisk(_ route: MKRoute) -> FloodRiskLevel {
        // Analyze the entire route for flood risk
        let samplePoints = samplePointsAlongRoute(route, count: 10)
        let risks = samplePoints.map { assessFloodRisk(at: $0) }
        
        if risks.contains(.extreme) { return .extreme }
        if risks.contains(.high) { return .high }
        if risks.contains(.medium) { return .medium }
        return .low
    }
    
    private func samplePointsAlongRoute(_ route: MKRoute, count: Int) -> [CLLocationCoordinate2D] {
        // Sample points along the route for flood risk assessment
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

// MARK: - Evacuation Center Model
struct EvacuationCenter {
    let name: String
    let coordinate: CLLocationCoordinate2D
    let capacity: Int
    let hasMedical: Bool
    let hasFood: Bool
    let hasShelter: Bool
}