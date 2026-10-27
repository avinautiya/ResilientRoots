import SwiftUI

struct SplashView: View {
    var onContinue: () -> Void = {}
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    HStack(spacing: 10) {
                        Image(systemName: "leaf.arrow.circlepath").font(.title2)
                        Text("RESILIENT ROOTS").font(AppType.label(11)).tracking(1.5)
                    }.foregroundStyle(AppPalette.accent).padding(.top, 24)
                    Spacer(minLength: 0)
                    VStack(alignment: .leading, spacing: 16) {
                        Text("A little clarity.\nA next step.").font(AppType.heading(35)).lineSpacing(-3)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Flood alerts, damage records, and recovery tasks. Start with what you need, at your own pace.")
                            .font(AppType.body(16)).lineSpacing(3).foregroundStyle(AppPalette.ink.opacity(0.75))
                    }
                    HStack(spacing: 18) {
                        CoastalArtwork().frame(width: 116, height: 118)
                        VStack(alignment: .leading, spacing: 14) {
                            introLabel("See local conditions", icon: "water.waves")
                            introLabel("Record what changed", icon: "camera")
                            introLabel("Make a recovery plan", icon: "checklist")
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.padding(.vertical, 18)
                    Spacer(minLength: 0)
                    Button(action: onContinue) {
                        HStack { Text("Find my starting point"); Spacer(); Image(systemName: "arrow.right") }
                            .font(AppType.label(16)).foregroundStyle(AppPalette.paper).padding(19)
                            .background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 13))
                    }.buttonStyle(.plain).padding(.bottom, 20)
                }.foregroundStyle(AppPalette.ink).padding(.horizontal, 26).frame(minHeight: geometry.size.height)
            }.background(AppPalette.paper)
        }.background(AppPalette.paper.ignoresSafeArea())
    }
    private func introLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon).font(AppType.label(12)).foregroundStyle(AppPalette.accent)
    }
}
#Preview { SplashView() }
