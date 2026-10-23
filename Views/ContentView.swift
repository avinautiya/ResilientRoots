import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            // Tab 1: Live flood map
            FloodAlertMapView()
                .tabItem {
                    Label("Flood Map", systemImage: "map.fill")
                }

            // Tab 2: AI Damage Intelligence (new core AI feature)
            AIFloodDamageView()
                .tabItem {
                    Label("AI Analysis", systemImage: "brain")
                }

            // Tab 3: Evacuation routing
            EvacuationRoutingView()
                .tabItem {
                    Label("Evacuation", systemImage: "car.fill")
                }

            // Tab 4: Recovery toolkit + gamification
            RecoveryToolkitView()
                .tabItem {
                    Label("Recovery", systemImage: "wrench.and.screwdriver.fill")
                }

            // Tab 5: More (advisor, financial aid, resources, settings)
            MoreView()
                .tabItem {
                    Label("More", systemImage: "ellipsis.circle.fill")
                }
        }
        .accentColor(.blue)
    }
}

#Preview {
    ContentView()
}
