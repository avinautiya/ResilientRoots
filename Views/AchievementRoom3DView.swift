import SwiftUI

struct AchievementRoom3DView: View {
    @StateObject private var manager = TaskManager.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var earnedOnly = false
    private var collection: [Achievement] { manager.userProgress.achievements }
    private var earned: [Achievement] { collection.filter { $0.isUnlocked }.sorted { ($0.unlockedDate ?? .distantPast) > ($1.unlockedDate ?? .distantPast) } }
    private var visible: [Achievement] { earnedOnly ? earned : collection }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    collectionHeader
                    if let next = manager.nextAchievement {
                        NavigationLink { detail(next) } label: { nextMilestone(next) }.buttonStyle(.plain)
                    }
                    Picker("Trophy collection", selection: $earnedOnly) {
                        Text("All milestones").tag(false)
                        Text("Earned (\(earned.count))").tag(true)
                    }.pickerStyle(.segmented)
                    if earnedOnly && earned.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("No earned trophies yet").font(.system(.title3, design: .default).bold())
                            Text("Your first completed task earns First Steps. Each task counts once.")
                            Button("See the next milestone") { earnedOnly = false }
                                .font(.headline).padding(.vertical, 10)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(20).background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        LazyVGrid(columns: typeSize.isAccessibilitySize ? [GridItem(.flexible())] : [GridItem(.adaptive(minimum: 145), spacing: 12)], alignment: .leading, spacing: 12) {
                            ForEach(visible) { achievement in
                                NavigationLink { detail(achievement) } label: { milestoneCard(achievement) }
                                    .buttonStyle(.plain)
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel(achievement.title)
                                    .accessibilityValue(achievement.isUnlocked ? "Earned" : manager.progress(for: achievement).label + " complete")
                                    .accessibilityHint("Shows requirements and reward")
                            }
                        }
                    }
                    Text("Trophies record your progress. There is no deadline to earn them.")
                        .font(.footnote).foregroundStyle(AppPalette.ink.opacity(0.75))
                }.padding(20)
            }.background(AppPalette.paper)
                .navigationTitle("Trophies").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }.tint(AppPalette.accent)
    }
    private var collectionHeader: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 7) {
                Text("THE RECOVERY COLLECTION").font(AppType.label(9)).tracking(1.3).foregroundStyle(AppPalette.accent)
                Text("Field honours").font(AppType.heading(28))
                Text("\(earned.count) of \(collection.count) earned · \(manager.userProgress.totalXP) XP")
                    .font(AppType.body(13)).foregroundStyle(AppPalette.ink.opacity(0.7))
            }.frame(maxWidth: .infinity, alignment: .leading)
            ZStack {
                Circle().stroke(AppPalette.accent.opacity(0.13), lineWidth: 6)
                Circle().trim(from: 0, to: Double(earned.count) / Double(max(1, collection.count)))
                    .stroke(AppPalette.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
                Image(systemName: "laurel.leading").offset(x: -12)
                Image(systemName: "laurel.trailing").offset(x: 12)
                Text("\(earned.count)").font(AppType.heading(21))
            }.foregroundStyle(AppPalette.accent).frame(width: 64, height: 64)
                .accessibilityElement(children: .ignore).accessibilityLabel("\(earned.count) of \(collection.count) trophies earned")
        }.foregroundStyle(AppPalette.ink)
    }
    private func nextMilestone(_ achievement: Achievement) -> some View {
        let progress = manager.progress(for: achievement)
        return VStack(alignment: .leading, spacing: 12) {
            Label("WITHIN REACH", systemImage: "flag.fill").font(AppType.label(10)).tracking(1.3)
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(achievement.title).font(AppType.heading(25)).fixedSize(horizontal: false, vertical: true)
                    Text(achievement.description).font(.subheadline)
                    Text("\(progress.label) complete").font(AppType.body(12))
                }.frame(maxWidth: .infinity, alignment: .leading)
                IllustratedAward(earned: false, emblem: achievement.icon)
                    .frame(width: 96, height: 112).rotationEffect(.degrees(6)).allowsHitTesting(false).accessibilityHidden(true)
            }
            ProgressView(value: progress.fraction).tint(AppPalette.sand)
            HStack {
                Text("View requirements").font(.subheadline.bold())
                Spacer()
                Text("+\(achievement.xpReward) XP").font(AppType.label(12)).foregroundStyle(AppPalette.sand)
                Image(systemName: "arrow.right")
            }.padding(.top, 4)
        }.foregroundStyle(AppPalette.paper).padding(20)
            .background(alignment: .bottomTrailing) { CoastalArtwork(dark: true).frame(width: 145, height: 88).opacity(0.3) }.background(AppPalette.ink, in: RoundedRectangle(cornerRadius: 18)).clipShape(RoundedRectangle(cornerRadius: 18))
    }
    private func milestoneCard(_ achievement: Achievement) -> some View {
        let progress = manager.progress(for: achievement)
        return VStack(spacing: 12) {
            IllustratedAward(earned: achievement.isUnlocked, emblem: achievement.icon)
                .frame(width: 112, height: 122).padding(.top, 3)
            Text(achievement.title).font(AppType.label(15)).foregroundStyle(AppPalette.ink)
                .multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 38)
                .fixedSize(horizontal: false, vertical: true)
            Text(achievement.isUnlocked ? "Earned" : progress.label + " complete")
                .font(AppType.body(11)).foregroundStyle(AppPalette.accent)
            ProgressView(value: achievement.isUnlocked ? 1 : progress.fraction).tint(achievement.isUnlocked ? AppPalette.sand : AppPalette.accent)
        }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(achievement.isUnlocked ? AppPalette.sand.opacity(0.12) : AppPalette.surface, in: RoundedRectangle(cornerRadius: 16))
    }
    private func detail(_ achievement: Achievement) -> some View {
        let progress = manager.progress(for: achievement)
        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                IllustratedAward(earned: achievement.isUnlocked, emblem: achievement.icon)
                    .frame(height: 260).padding(.vertical, 18).background(AppPalette.accentSurface, in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityHidden(true)
                Text(achievement.title).font(AppType.heading(30))
                Label(achievement.isUnlocked ? "Earned" : "In progress", systemImage: achievement.isUnlocked ? "checkmark.seal.fill" : "flag")
                    .font(.subheadline.bold()).foregroundStyle(AppPalette.accent)
                Text(achievement.description).font(.title3)
                if !achievement.isUnlocked {
                    ProgressView(value: progress.fraction)
                    Text("\(progress.label) complete").font(AppType.label(13))
                } else if let date = achievement.unlockedDate {
                    Text("Earned \(date.formatted(date: .abbreviated, time: .omitted))").font(.subheadline)
                }
                Label("\(achievement.xpReward) XP reward", systemImage: "sparkle").font(.headline)
                Text(achievement.title == "Streak Master" ? "A new completed task advances your streak once per day. Missed days do not remove earned trophies." : "Each task earns credit once. Reopening or deleting a task does not remove trophies you already earned.")
                    .font(.footnote).foregroundStyle(AppPalette.ink.opacity(0.75))
                Button {
                    manager.focusCategory = achievement.isUnlocked ? nil : progress.category
                    dismiss()
                } label: {
                    HStack {
                        Text(achievement.isUnlocked ? "Back to recovery checklist" : progress.category.map { "View " + $0.rawValue.lowercased() + " tasks" } ?? "Continue checklist")
                        Spacer(); Image(systemName: "arrow.right")
                    }.font(.headline).foregroundStyle(AppPalette.paper).padding(16)
                        .background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 10))
                }.buttonStyle(.plain)
            }.padding(20)
        }.background(AppPalette.paper).foregroundStyle(AppPalette.ink)
            .navigationTitle("Milestone").navigationBarTitleDisplayMode(.inline)
    }
}

// Enamel field medals: ribbon, machined rim and an individual achievement emblem.
struct IllustratedAward: View {
    var earned = true
    var emblem = "star.fill"
    var body: some View {
        GeometryReader { proxy in
            let unit = min(proxy.size.width, proxy.size.height) / 200
            ZStack {
                Canvas { context, size in
                    var c = context
                    c.translateBy(x: (size.width - 200 * unit) / 2, y: (size.height - 200 * unit) / 2)
                    c.scaleBy(x: unit, y: unit)
                    let gold = earned ? AppPalette.sand : Color(red: 0.73, green: 0.78, blue: 0.68)
                    func draw(_ points: [CGPoint], color: Color) {
                        var p = Path(); p.addLines(points); p.closeSubpath(); c.fill(p, with: .color(color))
                    }
                    draw([CGPoint(x: 54,y: 15),CGPoint(x: 85,y: 10),CGPoint(x: 103,y: 68),CGPoint(x: 76,y: 82)], color: AppPalette.accent)
                    draw([CGPoint(x: 115,y: 10),CGPoint(x: 146,y: 15),CGPoint(x: 124,y: 82),CGPoint(x: 97,y: 68)], color: AppPalette.green)
                    draw([CGPoint(x: 62,y: 14),CGPoint(x: 69,y: 13),CGPoint(x: 88,y: 74),CGPoint(x: 81,y: 78)], color: AppPalette.paper.opacity(0.8))
                    draw([CGPoint(x: 132,y: 13),CGPoint(x: 139,y: 14),CGPoint(x: 119,y: 78),CGPoint(x: 112,y: 74)], color: AppPalette.paper.opacity(0.8))
                    c.fill(Path(ellipseIn: CGRect(x: 27, y: 54, width: 146, height: 146)), with: .color(AppPalette.ink.opacity(0.15)))
                    c.fill(Path(ellipseIn: CGRect(x: 27, y: 49, width: 146, height: 146)), with: .color(gold))
                    c.stroke(Path(ellipseIn: CGRect(x: 30, y: 52, width: 140, height: 140)), with: .color(AppPalette.ink.opacity(0.75)), lineWidth: 1.3)
                    c.stroke(Path(ellipseIn: CGRect(x: 38, y: 60, width: 124, height: 124)), with: .color(AppPalette.paper.opacity(0.75)), lineWidth: 2)
                    c.fill(Path(ellipseIn: CGRect(x: 47, y: 69, width: 106, height: 106)), with: .color(earned ? AppPalette.ink : AppPalette.paper))
                    c.stroke(Path(ellipseIn: CGRect(x: 51, y: 73, width: 98, height: 98)), with: .color(gold.opacity(0.8)), lineWidth: 1)
                    for i in 0..<48 {
                        let a = Double(i) * .pi / 24
                        var tick = Path()
                        tick.move(to: CGPoint(x: 100 + cos(a) * 67, y: 122 + sin(a) * 67))
                        tick.addLine(to: CGPoint(x: 100 + cos(a) * 70, y: 122 + sin(a) * 70))
                        c.stroke(tick, with: .color(AppPalette.ink.opacity(0.4)), lineWidth: 0.8)
                    }
                    for band in 0..<3 {
                        var wave = Path(); wave.move(to: CGPoint(x: 72, y: 143 + band * 5))
                        wave.addCurve(to: CGPoint(x: 128, y: 143 + band * 5), control1: CGPoint(x: 90, y: 130 + band * 5), control2: CGPoint(x: 110, y: 156 + band * 5))
                        c.stroke(wave, with: .color(gold.opacity(0.75)), lineWidth: 1.5)
                    }
                }
                Image(systemName: emblem).font(.system(size: 35 * unit, weight: .medium))
                    .foregroundStyle(earned ? AppPalette.sand : AppPalette.accent)
                    .position(x: proxy.size.width / 2, y: (proxy.size.height - 200 * unit) / 2 + 112 * unit)
            }
        }.accessibilityHidden(true).allowsHitTesting(false)
    }
}

#Preview("Trophy collection") {
    AchievementRoom3DView()
}

struct MilestoneSeal: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        for i in 0...180 {
            let angle = Double(i) / 180 * Double.pi * 2
            let radius = min(rect.width, rect.height) * CGFloat(0.46 + 0.025 * cos(angle * 12))
            let point = CGPoint(x: rect.midX + CGFloat(cos(angle)) * radius, y: rect.midY + CGFloat(sin(angle)) * radius)
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        p.closeSubpath(); return p
    }
}
