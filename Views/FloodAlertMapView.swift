import SwiftUI
import MapKit
import CoreLocation

// MARK: - Location Manager
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    @Published var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 30.3037, longitude: -81.6546),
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
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(text)
                .font(AppType.label(10)).lineLimit(1)
        }
        .padding(.trailing, 5)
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
                    .font(.system(.title2, design: .default))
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
                    .font(.system(.title3, design: .default))
                    .fontWeight(.semibold)
                
                Text(alert.description)
                    .font(.system(.body, design: .default))
                    .foregroundColor(AppPalette.ink)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Severity Level: \(alert.severity)")
                    .font(AppType.label(15))
                    .foregroundColor(colorForSeverity(alert.severity))
                
                Text("Radius: \(Int(alert.radius)) meters")
                    .font(.system(.subheadline, design: .default))
                
                Text("Location: \(alert.center.latitude, specifier: "%.4f"), \(alert.center.longitude, specifier: "%.4f")")
                    .font(.system(.subheadline, design: .default))
                    .foregroundColor(AppPalette.ink)
                
                Text("Issued: \(alert.timestamp, formatter: fullDateFormatter)")
                    .font(.system(.subheadline, design: .default))
                    .foregroundColor(AppPalette.ink)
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
                .background(AppPalette.ink)
                .foregroundColor(AppPalette.paper)
                .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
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

    var onOpenAssessment: () -> Void = {}
    var onOpenRoutes: () -> Void = {}
    var onOpenRecovery: () -> Void = {}
    @State private var showingFullMap = false
    @State private var showingOutlook = false
    @State private var showingBeacon = false
    @State private var expandedCamera: MapCameraPosition = .automatic

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("RESILIENT ROOTS / JACKSONVILLE").font(AppType.label(10)).tracking(1.7).foregroundStyle(AppPalette.accent)
                            Text("What do you\nneed today?").font(AppType.heading(29)).lineSpacing(-2)
                        }.frame(maxWidth: .infinity, alignment: .leading)
                        JacksonvilleRiverDrawing().frame(width: 100, height: 104).rotationEffect(.degrees(-5))
                    }.padding(.top, 8)

                    Button { showingOutlook = true } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "chart.xyaxis.line").font(.system(size: 28, weight: .light))
                            VStack(alignment: .leading, spacing: 5) {
                                Text("St. Johns flood outlook").font(AppType.label(17))
                                Text("Rain, tide & wind · next 24 hours").font(AppType.body(12)).opacity(0.85)
                            }
                            Spacer(); Image(systemName: "arrow.up.right")
                        }.foregroundStyle(AppPalette.paper).padding(18).background(AppPalette.ink, in: RoundedRectangle(cornerRadius: 15))
                    }.buttonStyle(.plain)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("Around you", systemImage: "location.circle").font(AppType.label(16))
                            Spacer()
                            Button { dataManager.fetchFloodData() } label: {
                                Image(systemName: "arrow.clockwise").frame(width: 44, height: 44)
                            }.disabled(dataManager.isLoading).accessibilityLabel("Refresh flood alerts")
                        }
                        alertStatus
                        Button { expandedCamera = .region(locationManager.region); showingFullMap = true } label: {
                            floodMap(interactive: false)
                                .frame(height: 224).allowsHitTesting(false)
                                .overlay(alignment: .bottomTrailing) {
                                    Label("Open map", systemImage: "arrow.up.left.and.arrow.down.right")
                                        .font(AppType.label(11)).padding(.horizontal, 12).padding(.vertical, 9)
                                        .foregroundStyle(AppPalette.ink).background(AppPalette.surface, in: Capsule()).padding(10)
                                }
                                .padding(.horizontal, -20)
                        }.buttonStyle(.plain).accessibilityLabel("Open interactive flood map")
                        HStack(alignment: .center) {
                            Text(dataManager.officialPointAlerts == nil ? "Mapped alerts within 50 km" : "Official alerts at your location").font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.65))
                            Spacer()
                            Button(action: onOpenRoutes) {
                                Label("Plan a route", systemImage: "arrow.up.right").font(AppType.label(12))
                            }.frame(minHeight: 44)
                        }
                    }.padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 13) {
                        Text("Take it from here").font(AppType.heading(20))
                        HStack(alignment: .top, spacing: 12) {
                            overviewAction("Record damage", detail: "Start with a photo", icon: "camera.viewfinder", color: AppPalette.accentSurface, action: onOpenAssessment)
                            overviewAction("Roots Beacon", detail: "Track each room", icon: "checklist", color: AppPalette.sand.opacity(0.22)) { showingBeacon = true }
                        }
                    }
                    Button { showingARVisualizer = true } label: {
                        HStack(spacing: 13) {
                            Image(systemName: "view.3d").font(.system(size: 24)).foregroundStyle(AppPalette.accent)
                                .frame(width: 44, height: 46).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 11))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Get to know the water").font(AppType.label(15))
                                Text("See flooding in 3D").font(AppType.body(12)).foregroundStyle(AppPalette.ink.opacity(0.7))
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.caption.bold())
                        }.padding(16).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain)
                }.padding(.horizontal, 20).padding(.bottom, 22)
            }.background(AppPalette.paper).foregroundStyle(AppPalette.ink).tint(AppPalette.accent)
                .toolbar(.hidden, for: .navigationBar)
                .fullScreenCover(isPresented: $showingFullMap) {
                    NavigationStack {
                        floodMap(interactive: true)
                            .safeAreaInset(edge: .bottom, spacing: 0) {
                                VStack(alignment: .leading, spacing: 10) {
                                    alertStatus
                                    HStack {
                                        LegendItem(color: .red, text: "High")
                                        LegendItem(color: .orange, text: "Medium")
                                        LegendItem(color: .yellow, text: "Low")
                                        Spacer()
                                        Button { expandedCamera = .region(MKCoordinateRegion(center: locationManager.userLocation?.coordinate ?? locationManager.region.center, span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))) } label: {
                                            Label("Locate me", systemImage: "location.fill").font(AppType.label(12)).frame(minHeight: 44)
                                        }
                                    }
                                }.padding(.horizontal, 18).padding(.top, 12).background(AppPalette.paper)
                            }
                            .navigationTitle("Flood map").navigationBarTitleDisplayMode(.inline)
                            .toolbar {
                                ToolbarItem(placement: .cancellationAction) { Button("Done") { showingFullMap = false } }
                                ToolbarItem(placement: .primaryAction) {
                                    Button { dataManager.fetchFloodData() } label: { Image(systemName: "arrow.clockwise") }
                                        .disabled(dataManager.isLoading).accessibilityLabel("Refresh flood alerts")
                                }
                            }
                    }.tint(AppPalette.accent).preferredColorScheme(.light)
                        .sheet(isPresented: $showingAlertDetail) { if let alert = selectedAlert { AlertDetailView(alert: alert) } }
                }
                .sheet(isPresented: $showingARVisualizer) { ARFloodVisualizerView() }
                .sheet(isPresented: $showingBeacon) { RootsBeaconView() }
            .sheet(isPresented: $showingOutlook) { JacksonvilleOutlookView() }
                .onAppear {
                    if let loc = locationManager.userLocation { dataManager.updateUserLocation(loc) }
                    dataManager.fetchFloodData(); dataManager.startAutoRefresh()
                }
                .onChange(of: locationManager.userLocation) { _, location in
                    if let location {
                        let changed = dataManager.userLocation.map { $0.distance(from: location) > 5000 } ?? true
                        dataManager.updateUserLocation(location)
                        if changed { dataManager.fetchFloodData() }
                    }
                }
        }
    }

    private var alertStatus: some View {
        Group {
            if dataManager.isLoading {
                HStack(spacing: 10) { ProgressView(); Text("Checking nearby flood alerts…") }.font(AppType.body(13))
            } else if let error = dataManager.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle").font(AppType.body(13)).foregroundStyle(AppPalette.ink)
            } else {
                let count = dataManager.officialPointAlerts?.count ?? dataManager.nearbyAlerts.count
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: count == 0 ? "info.circle" : "exclamationmark.triangle.fill")
                        .foregroundStyle(count == 0 ? AppPalette.accent : AppPalette.ink)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(count == 0 ? "No nearby alerts reported" : "\(count) nearby flood alert\(count == 1 ? "" : "s")")
                            .font(AppType.label(14))
                        Text(count == 0 ? "Conditions can change. Check local updates." : "Some coastal alerts have no map outline. Check the outlook for official details.")
                            .font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.65))
                    }
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func floodMap(interactive: Bool) -> some View {
        if interactive {
            Map(position: $expandedCamera) {
                UserAnnotation()
                ForEach(dataManager.alerts) { zone in
                    MapCircle(center: zone.center, radius: max(1, zone.radius))
                        .foregroundStyle(colorForSeverity(zone.severity).opacity(0.16))
                        .stroke(colorForSeverity(zone.severity), lineWidth: 1.5)
                    Annotation(zone.title, coordinate: zone.center) {
                        Button { selectedAlert = zone; showingAlertDetail = true } label: {
                            Label("Level \(zone.severity)", systemImage: "exclamationmark.triangle.fill")
                                .font(AppType.label(11)).padding(8)
                                .foregroundStyle(AppPalette.ink).background(AppPalette.surface, in: Capsule())
                        }.buttonStyle(.plain).accessibilityLabel("Open alert: " + zone.title)
                    }
                }
            }
        } else {
            Map(coordinateRegion: $locationManager.region, interactionModes: [], showsUserLocation: true,
                annotationItems: dataManager.nearbyAlerts) { zone in
                MapAnnotation(coordinate: zone.center) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(colorForSeverity(zone.severity))
                        .padding(5).background(AppPalette.surface, in: Circle())
                }
            }
        }
    }

    private func overviewAction(_ title: String, detail: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack { FieldSketch(kind: icon.contains("camera") ? .camera : .checklist).frame(width: 55, height: 50); Spacer(); Image(systemName: "arrow.up.right").font(.caption.bold()) }
                Text(title).font(AppType.label(15)).fixedSize(horizontal: false, vertical: true)
                Text(detail).font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.7)).fixedSize(horizontal: false, vertical: true)
            }.frame(maxWidth: .infinity, minHeight: 108, alignment: .topLeading).padding(16)
                .background(color, in: RoundedRectangle(cornerRadius: 15))
        }.buttonStyle(.plain)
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
