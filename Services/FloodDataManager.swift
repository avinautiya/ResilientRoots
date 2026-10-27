import Foundation
import CoreLocation
import Combine

// MARK: - FloodDataManager for NOAA API
class FloodDataManager: ObservableObject {
    @Published var alerts: [FloodZone] = []
    @Published var nearbyAlerts: [FloodZone] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var officialPointAlerts: [String]?
    @Published var pointWarningPresent = false
    private var requestID = UUID()

    /// Radius in meters used for proximity filtering (50 km)
    static let proximityRadius: CLLocationDistance = 50_000

    var userLocation: CLLocation?

    private var refreshTimer: Timer?
    private let noaaAPIURL = "https://api.weather.gov/alerts/active?event=Flood%20Warning,Flood%20Watch,Flash%20Flood%20Warning,Flash%20Flood%20Watch,Coastal%20Flood%20Warning,Coastal%20Flood%20Watch,Coastal%20Flood%20Advisory"

    func fetchFloodData(completion: ((Bool) -> Void)? = nil) {
        isLoading = true
        errorMessage = nil
        let id = UUID(); requestID = id
        let queryLocation = userLocation
        let address = queryLocation.map { "https://api.weather.gov/alerts/active?point=\($0.coordinate.latitude),\($0.coordinate.longitude)" } ?? noaaAPIURL

        guard let url = URL(string: address) else {
            DispatchQueue.main.async {
                guard self.requestID == id else { completion?(false); return }
                self.officialPointAlerts = nil; self.pointWarningPresent = false
                self.isLoading = false
                self.errorMessage = "Invalid API URL"
                completion?(false)
            }
            return
        }

        var request = URLRequest(url: url, timeoutInterval: 25)
        request.setValue("ResilientRoots (https://github.com/avinautiya/ResilientRoots)", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                guard self.requestID == id else { completion?(false); return }
                self.officialPointAlerts = nil; self.pointWarningPresent = false
                self.isLoading = false
                defer { completion?(self.errorMessage == nil) }

                if let error = error {
                    self.errorMessage = "Network error: \(error.localizedDescription)"
                    return
                }

                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                    self.errorMessage = "Flood alerts are temporarily unavailable"
                    return
                }
                guard let data = data else {
                    self.errorMessage = "No data received"
                    return
                }

                do {
                    let decoder = JSONDecoder()
                    let dateFormatter = DateFormatter()
                    dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
                    decoder.dateDecodingStrategy = .formatted(dateFormatter)

                    let apiResponse = try decoder.decode(FloodAPIResponse.self, from: data)
                    self.apply(apiResponse.features, pointQuery: queryLocation != nil)

                } catch {
                    self.errorMessage = "Failed to parse data: \(error.localizedDescription)"
                }
            }
        }.resume()
    }

    func apply(_ features: [Feature], pointQuery: Bool) {
        let floodFeatures = features.filter { $0.properties.event.lowercased().contains("flood") }
        officialPointAlerts = pointQuery ? floodFeatures.map { $0.properties.headline ?? $0.properties.event } : nil
        pointWarningPresent = pointQuery && floodFeatures.contains { $0.properties.event.lowercased().contains("warning") }
        alerts = convertToFloodZones(floodFeatures)
        nearbyAlerts = filterByProximity(alerts)
    }

    /// Filters flood zones to only those whose center is within proximityRadius of the user.
    /// Falls back to all alerts when user location is unavailable.
    func filterByProximity(_ zones: [FloodZone]) -> [FloodZone] {
        guard let userLoc = userLocation else { return zones }
        return zones.filter { zone in
            let zoneCenter = CLLocation(latitude: zone.center.latitude, longitude: zone.center.longitude)
            return userLoc.distance(from: zoneCenter) <= FloodDataManager.proximityRadius
        }
    }

    /// Call this whenever a fresh user location is available so nearbyAlerts updates instantly.
    func updateUserLocation(_ location: CLLocation) {
        userLocation = location
        nearbyAlerts = filterByProximity(alerts)
    }
    
    func startAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { _ in
            self.fetchFloodData()
        }
    }
    
    func stopAutoRefresh() {
        refreshTimer?.invalidate()
        refreshTimer = nil
    }
    
    private func convertToFloodZones(_ features: [Feature]) -> [FloodZone] {
        return features.compactMap { feature in
            guard let geometry = feature.geometry,
                  let coordinates = geometry.coordinates?.first,
                  coordinates.count >= 3, coordinates.allSatisfy({ $0.count >= 2 && $0[0].isFinite && $0[1].isFinite }) else {
                return nil
            }
            
            let properties = feature.properties
            
            // Calculate center from polygon coordinates
            let center = calculateCenterFromCoordinates(coordinates)
            
            // Determine severity from event type
            let severity = severityFromEvent(properties.event)
            
            // Parse dates
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            
            let timestamp = dateFormatter.date(from: properties.sent ?? "") ?? Date()
            let expires = dateFormatter.date(from: properties.expires ?? "") ?? Date().addingTimeInterval(3600)
            
            // Calculate radius based on severity and actual flood report data
            let radius = calculateRadiusFromSeverity(severity: severity, event: properties.event)
            
            return FloodZone(
                id: feature.id,
                center: center,
                radius: radius,
                severity: severity,
                title: properties.headline ?? properties.event,
                description: properties.description ?? properties.areaDesc ?? "No description available",
                timestamp: timestamp,
                expires: expires
            )
        }
    }
    
    private func calculateCenterFromCoordinates(_ coordinates: [[Double]]) -> CLLocationCoordinate2D {
        let latitudes = coordinates.map { $0[1] }
        let longitudes = coordinates.map { $0[0] }
        
        let avgLat = latitudes.reduce(0, +) / Double(latitudes.count)
        let avgLon = longitudes.reduce(0, +) / Double(longitudes.count)
        
        return CLLocationCoordinate2D(latitude: avgLat, longitude: avgLon)
    }
    
    private func severityFromEvent(_ event: String) -> Int {
        switch event.lowercased() {
        case let str where str.contains("flash flood warning"):
            return 3
        case let str where str.contains("flood warning"):
            return 2
        case let str where str.contains("watch"):
            return 1
        default:
            return 1
        }
    }
    
    private func calculateRadiusFromSeverity(severity: Int, event: String) -> Double {
        // Base radius in meters based on actual flood report data
        let baseRadius: Double
        
        switch severity {
        case 3: // Flash Flood Warning - most severe
            baseRadius = 15000 // 15km radius for flash floods
        case 2: // Flood Warning - moderate to severe
            baseRadius = 25000 // 25km radius for flood warnings
        case 1: // Watch - potential flooding
            baseRadius = 35000 // 35km radius for flood watches
        default:
            baseRadius = 20000 // 20km default radius
        }
        
        // Adjust based on specific event type
        let eventLower = event.lowercased()
        if eventLower.contains("major") || eventLower.contains("severe") {
            return baseRadius * 1.5 // 50% larger for major events
        } else if eventLower.contains("minor") {
            return baseRadius * 0.7 // 30% smaller for minor events
        } else if eventLower.contains("urban") || eventLower.contains("city") {
            return baseRadius * 0.8 // Slightly smaller for urban areas
        } else if eventLower.contains("rural") || eventLower.contains("county") {
            return baseRadius * 1.2 // Larger for rural areas
        }
        
        return baseRadius
    }
    
    deinit {
        stopAutoRefresh()
    }
}
