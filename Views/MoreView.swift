import SwiftUI

struct MoreView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Custom Tab Bar
                customTabBar
                
                // Main Content
                TabView(selection: $selectedTab) {
                    FloodAdvisorView()
                        .tag(0)
                    
                    AidResourcesView()
                        .tag(1)
                    
                    SettingsView()
                        .tag(2)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            }
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.large)
        }
    }
    
    private var customTabBar: some View {
        HStack(spacing: 12) {
            ForEach(0..<3) { index in
                Button(action: {
                    selectedTab = index
                }) {
                    VStack(spacing: 8) {
                        Image(systemName: tabIcon(for: index))
                            .font(.system(size: 24, weight: .medium))
                        Text(tabTitle(for: index))
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(selectedTab == index ? .white : .primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 70)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(selectedTab == index ? Color.blue : Color(.systemGray6))
                            .shadow(color: selectedTab == index ? Color.blue.opacity(0.3) : Color.clear, radius: 4, x: 0, y: 2)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(selectedTab == index ? Color.blue : Color.clear, lineWidth: 2)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(Color(.separator)),
            alignment: .top
        )
    }
    
    private func tabIcon(for index: Int) -> String {
        switch index {
        case 0: return "brain.head.profile"
        case 1: return "person.2"
        case 2: return "gearshape"
        default: return "circle"
        }
    }
    
    private func tabTitle(for index: Int) -> String {
        switch index {
        case 0: return "AI Assistant"
        case 1: return "Resources"
        case 2: return "Settings"
        default: return ""
        }
    }
}

#Preview {
    MoreView()
}
