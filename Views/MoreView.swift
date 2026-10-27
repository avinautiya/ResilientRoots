import SwiftUI

struct MoreView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ZStack(alignment: .topLeading) {
                        CoastalArtwork(dark: true).frame(height: 145).padding(.leading, 90).offset(y: 135)
                        VStack(alignment: .leading, spacing: 12) {
                            Text("YOU DON'T HAVE TO DO IT ALONE").font(AppType.label(9)).tracking(1.3)
                            Text("A little help,\nalong the way.").font(AppType.heading(30)).lineSpacing(-2)
                        }.foregroundStyle(AppPalette.paper).padding(22)
                    }.frame(height: 232, alignment: .topLeading).background(AppPalette.ink).clipShape(RoundedRectangle(cornerRadius: 18))
                    NavigationLink { FirstCoastGuideView() } label: {
                        HStack(spacing: 14) {
                            JacksonvilleRiverDrawing().frame(width: 65, height: 70)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("The First Coast field guide").font(AppType.heading(20))
                                Text("Local conditions. Clear next steps.").font(AppType.body(12))
                            }
                            Spacer(minLength: 0); Image(systemName: "arrow.up.right")
                        }.padding(16).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 14))
                    }
                    Text("Where would you like to start?").font(AppType.heading(20))
                    NavigationLink { FloodAdvisorView() } label: {
                        HStack(spacing: 18) {
                            FieldSketch(kind: .conversation).frame(width: 62, height: 72)
                                .background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 16))
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Talk it through").font(AppType.heading(21))
                                Text("Ask the recovery advisor about your next steps.").font(AppType.body(13)).foregroundStyle(AppPalette.ink.opacity(0.7))
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right").font(.subheadline.bold())
                        }.padding(18).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 16))
                    }
                    HStack(alignment: .top, spacing: 12) {
                        NavigationLink { AidResourcesView() } label: {
                            tile("Local support", subtitle: "People & services", icon: "person.2.fill", color: AppPalette.accentSurface)
                        }
                        NavigationLink { SettingsView() } label: {
                            tile("Your settings", subtitle: "Alerts & preferences", icon: "slider.horizontal.3", color: AppPalette.sand.opacity(0.23))
                        }
                    }
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "heart.text.clipboard").foregroundStyle(AppPalette.accent)
                        Text("Keep important contacts and recovery notes somewhere you can reach them offline.")
                            .font(AppType.body(12)).foregroundStyle(AppPalette.ink.opacity(0.75))
                    }.padding(.horizontal, 4).padding(.top, 4)
                }.padding(20)
            }.background(AppPalette.paper).foregroundStyle(AppPalette.ink)
                .buttonStyle(.plain).tint(AppPalette.accent)
                .navigationTitle("Help & resources").navigationBarTitleDisplayMode(.inline)
        }
    }
    private func tile(_ title: String, subtitle: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Image(systemName: icon).font(.system(size: 24))
                Spacer()
                Image(systemName: "arrow.up.right").font(.caption.bold())
            }.padding(.bottom, 9)
            Text(title).font(AppType.heading(19)).fixedSize(horizontal: false, vertical: true)
            Text(subtitle).font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.7))
        }.frame(maxWidth: .infinity, minHeight: 140, alignment: .topLeading).padding(17)
            .background(color, in: RoundedRectangle(cornerRadius: 16))
    }
}
#Preview { MoreView() }


struct FirstCoastGuideView: View {
    @State private var showingOutlook = false
    @State private var showingWaterline = false
    @State private var showingJournal = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                JacksonvilleRiverDrawing().frame(height: 140)
                Text("Built around the river.\nDesigned around people.").font(AppType.heading(27))
                Text("Jacksonville is where river and coast meet. High tides and northeast winds can compound flooding in the lower St. Johns. Our guide connects official information, ways to understand water depth, and your own recovery records.").font(AppType.body(14))
                guideStep("01", title: "Understand the conditions", text: "Check official warnings first. Explore rainfall, tide and wind together in the outlook, including its sources and limitations.")
                Button("Open St. Johns outlook") { showingOutlook = true }.font(AppType.label(14)).frame(minHeight: 44)
                Link("NWS Jacksonville briefing", destination: URL(string: "https://www.weather.gov/jax/briefings")!)
                Link("JaxReady: local instructions and resources", destination: URL(string: "https://www.jaxready.com/")!)
                guideStep("02", title: "Put depth into perspective", text: "Use the waterline view to explore illustrative depths. Camera AR is a separate physical-iPhone feature; its water level is chosen by you, not forecast for your address.")
                Button("Open waterline view") { showingWaterline = true }.font(AppType.label(14)).frame(minHeight: 44)
                guideStep("03", title: "Keep the next step manageable", text: "Record observations offline in the journal. In the Recovery tab, organize tasks and track milestones at your own pace. Field notes are separate from Roots Beacon’s simulated sensor records.")
                Button("Open offline journal") { showingJournal = true }.font(AppType.label(14)).frame(minHeight: 44)
                DisclosureGroup("About these features") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("The app includes weather information, official warnings, adjustable 3D water views, recovery checklists, medals, and offline notes. Camera AR requires supported hardware and further physical-device validation.")
                        Text("Route comparison uses made-up example roads to show how choices change. Roots Beacon shows sample sensor readings with no physical device connected. These features do not establish route or building safety.")
                        Text("The photo assessment and recovery advisor use an external AI service. Their output can contain errors. The numerical outlook is calculated separately from official feed inputs.")
                    }.font(AppType.body(12)).padding(.top, 12)
                }.font(AppType.label(14))
            }.padding(20)
        }.background(AppPalette.paper).foregroundStyle(AppPalette.ink).tint(AppPalette.accent)
            .navigationTitle("First Coast guide").navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingOutlook) { JacksonvilleOutlookView() }
            .sheet(isPresented: $showingWaterline) { FloodWaterlineARView() }
            .sheet(isPresented: $showingJournal) { RecoveryJournalView() }
    }
    private func guideStep(_ number: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number).font(AppType.heading(25)).foregroundStyle(AppPalette.accent)
            VStack(alignment: .leading, spacing: 8) { Text(title).font(AppType.heading(20)); Text(text).font(AppType.body(13)) }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(16).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}
