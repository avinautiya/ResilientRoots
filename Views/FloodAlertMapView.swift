import SwiftUI
import MapKit
import CoreLocation

// MARK: - Location Manager
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.3382, longitude: -122.0444),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    
    @Published var userLocation: CLLocation?
    private var hasInitializedLocation = false
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.first else { return }
        
        DispatchQueue.main.async {
            self.userLocation = location
            
            // Only update the region once when we first get the user's location
            if !self.hasInitializedLocation {
                self.region = MKCoordinateRegion(
                    center: location.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                )
                self.hasInitializedLocation = true
            }
        }
    }
    
    // Method to manually center on user location if needed
    func centerOnUserLocation() {
        guard let location = userLocation else { return }
        withAnimation(.easeInOut(duration: 0.5)) {
            region = MKCoordinateRegion(
                center: location.coordinate,
                span: region.span // Keep current zoom level
            )
        }
    }
}

// MARK: - Supporting Views
struct LegendItem: View {
    let color: Color
    let text: String
    
    var body: some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
            Text(text)
                .font(.caption)
        }
        .padding(.horizontal, 8)
    }
}

struct AlertDetailView: View {
    let alert: FloodZone
    @Environment(\.presentationMode) var presentationMode
    @StateObject private var locationService = LocationService.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with close button
            HStack {
                Text("Flood Alert Details")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
                .buttonStyle(.bordered)
            }
            .padding(.bottom, 8)
            
            VStack(alignment: .leading, spacing: 8) {
                Text(alert.title)
                    .font(.title3)
                    .fontWeight(.semibold)
                
                Text(alert.description)
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Severity Level: \(alert.severity)")
                    .font(.headline)
                    .foregroundColor(colorForSeverity(alert.severity))
                
                Text("Radius: \(Int(alert.radius)) meters")
                    .font(.subheadline)
                
                Text("Location: \(alert.center.latitude, specifier: "%.4f"), \(alert.center.longitude, specifier: "%.4f")")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text("Issued: \(alert.timestamp, formatter: fullDateFormatter)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            // Financial Impact Button
            Button(action: {
                // Update location service with current alert severity
                let severity: FloodSeverity
                switch alert.severity {
                case 3: severity = .severe
                case 2: severity = .moderate
                default: severity = .minor
                }
                locationService.updateFloodSeverity(severity)
                presentationMode.wrappedValue.dismiss()
            }) {
                HStack {
                    Image(systemName: "dollarsign.circle")
                    Text("Review Financial Impact")
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(8)
            }
            
            Spacer()
        }
        .padding()
        .frame(minWidth: 400, minHeight: 300)
    }
    
    func colorForSeverity(_ severity: Int) -> Color {
        switch severity {
        case 3: return .red
        case 2: return .orange
        default: return .yellow
        }
    }
    
    private var fullDateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }
}

// MARK: - Main View
struct FloodAlertMapView: View {
    @StateObject private var locationManager = LocationManager()
    @StateObject private var dataManager = FloodDataManager()
    @State private var showingAlertDetail = false
    @State private var selectedAlert: FloodZone?
    @State private var showingARVisualizer = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            ZStack {
                Text("Flood Alert Map")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity, alignment: .center)

                HStack {
                    Button(action: { locationManager.centerOnUserLocation() }) {
                        Image(systemName: "location")
                            .foregroundColor(.blue)
                            .font(.title2)
                    }
                    Spacer()
                    Button(action: { dataManager.fetchFloodData() }) {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.blue)
                            .font(.title2)
                    }
                    .disabled(dataManager.isLoading)
                }
                .padding(.horizontal)
            }
            .padding(.top)

            // Loading / error indicators
            if dataManager.isLoading {
                HStack {
                    ProgressView().scaleEffect(0.8)
                    Text("Loading flood data...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
            if let errorMessage = dataManager.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
            }

            // Nearby alert count badge
            let nearbyCount = dataManager.nearbyAlerts.count
            if !dataManager.isLoading {
                HStack(spacing: 6) {
                    Image(systemName: nearbyCount == 0 ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundColor(nearbyCount == 0 ? .green : .orange)
                    Text(nearbyCount == 0
                         ? "No active flood alerts within 50 km of you"
                         : "\(nearbyCount) flood alert\(nearbyCount == 1 ? "" : "s") within 50 km of you")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }

            // Map
            Map(coordinateRegion: $locationManager.region,
                interactionModes: .all,
                showsUserLocation: true,
                annotationItems: dataManager.alerts) { zone in

                MapAnnotation(coordinate: zone.center) {
                    VStack {
                        let circleSize = CGFloat(60 + (zone.severity * 20))
                        Circle()
                            .fill(colorForSeverity(zone.severity).opacity(0.3))
                            .frame(width: circleSize, height: circleSize)
                            .overlay(Circle().stroke(colorForSeverity(zone.severity), lineWidth: 2))
                            .onTapGesture {
                                selectedAlert = zone
                                showingAlertDetail = true
                            }
                        Text("⚠️ Level \(zone.severity)")
                            .font(.caption2)
                            .foregroundColor(.white)
                            .padding(2)
                            .background(colorForSeverity(zone.severity))
                            .cornerRadius(4)
                    }
                }
            }
            .onAppear {
                dataManager.fetchFloodData()
                dataManager.startAutoRefresh()
                // Seed location so proximity filtering works on first load
                if let loc = locationManager.userLocation {
                    dataManager.updateUserLocation(loc)
                }
            }
            .onChange(of: locationManager.userLocation) { _, newLocation in
                if let loc = newLocation {
                    dataManager.updateUserLocation(loc)
                }
            }
            .frame(maxHeight: .infinity)

            // Bottom panel: legend + prominent 3D Visualizer card
            VStack(spacing: 0) {
                // Legend row
                HStack {
                    LegendItem(color: .red, text: "High Risk")
                    LegendItem(color: .orange, text: "Medium Risk")
                    LegendItem(color: .yellow, text: "Low Risk")
                    Spacer()
                    Text("Updated \(Date(), formatter: timeFormatter)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)

                // Prominent 3D Flood Visualizer CTA
                Button(action: { showingARVisualizer = true }) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.blue.opacity(0.18))
                                .frame(width: 44, height: 44)
                            Image(systemName: "view.3d")
                                .font(.title2)
                                .foregroundColor(.blue)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("3D Flood Visualizer")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Text("See projected flood depths as a 3D scene")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
        .sheet(isPresented: $showingAlertDetail) {
            if let alert = selectedAlert {
                AlertDetailView(alert: alert)
            }
        }
        .sheet(isPresented: $showingARVisualizer) {
            ARFloodVisualizerView()
        }
    }
    
    func colorForSeverity(_ severity: Int) -> Color {
        switch severity {
        case 3: return .red
        case 2: return .orange
        default: return .yellow
        }
    }
    
    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }
}
