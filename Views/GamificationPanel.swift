import SwiftUI

struct GamificationPanel: View {
    @StateObject private var manager = TaskManager.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingRoom = false
    private var completed: Int { manager.tasks.filter { $0.isCompleted }.count }
    private var progress: Double { manager.tasks.isEmpty ? 0 : Double(completed) / Double(manager.tasks.count) }
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Label("RECOVERY PLAN", systemImage: "water.waves")
                        .font(AppType.label(10)).tracking(1.8)
                    Spacer()
                    Text("LEVEL \(manager.userProgress.level)").font(AppType.label(10))
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(AppPalette.paper.opacity(0.12), in: Capsule())
                }.foregroundStyle(AppPalette.paper.opacity(0.85))
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("Back to\nsolid ground.").font(AppType.heading(27)).lineSpacing(-2)
                            .lineLimit(2).minimumScaleFactor(0.8)
                        Text("\(manager.tasks.count - completed) tasks left in your plan")
                            .font(AppType.body(13)).foregroundStyle(AppPalette.paper.opacity(0.8))
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    IllustratedAward().frame(width: 102, height: 116)
                        .rotationEffect(.degrees(-4)).allowsHitTesting(false).accessibilityHidden(true)
                }.foregroundStyle(AppPalette.paper)
                VStack(alignment: .leading, spacing: 8) {
                    ProgressView(value: progress).tint(AppPalette.sand)
                    HStack {
                        Text("\(completed) of \(manager.tasks.count) complete")
                        Spacer()
                        Label("\(manager.activeStreak) day streak", systemImage: "flame.fill")
                    }.font(AppType.label(11)).foregroundStyle(AppPalette.paper.opacity(0.9))
                }
            }.padding(20).padding(.bottom, 8)
                .background(alignment: .bottomTrailing) {
                    CoastalArtwork(dark: true).frame(width: 210, height: 155).opacity(0.32).offset(x: 30, y: 42)
                }
                .background(AppPalette.ink).clipped()
            Button { showingRoom = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: "trophy.fill").font(.system(size: 20)).foregroundStyle(AppPalette.ink)
                        .frame(width: 42, height: 42).background(AppPalette.sand, in: Circle())
                        .symbolEffect(.bounce, value: manager.userProgress.totalXP)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("The trophy shelf").font(AppType.label(15))
                        Text(manager.nextAchievement.map { "Next up: " + $0.title + " · " + manager.progress(for: $0).label } ?? "All milestones earned")
                            .font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.7))
                    }
                    Spacer(minLength: 3)
                    Image(systemName: "arrow.up.right").font(.subheadline.bold())
                }.foregroundStyle(AppPalette.ink).padding(16).background(AppPalette.sand.opacity(0.20))
            }.buttonStyle(.plain)
        }.clipShape(RoundedRectangle(cornerRadius: 18))
            .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.8), value: completed)
            .sheet(isPresented: $showingRoom) { AchievementRoom3DView() }
    }
}
#Preview { GamificationPanel().padding() }

