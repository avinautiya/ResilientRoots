import SwiftUI
import UserNotifications
import Foundation

// MARK: - Task Model
struct RecoveryTask: Identifiable, Codable {
    let id: UUID
    var title: String
    var isCompleted: Bool
    var dateAdded: Date
    var priority: TaskPriority
    var xpValue: Int
    var category: TaskCategory
    
    init(title: String, priority: TaskPriority = .medium, category: TaskCategory = .general) {
        self.id = UUID()
        self.title = title
        self.isCompleted = false
        self.dateAdded = Date()
        self.priority = priority
        self.category = category
        self.xpValue = priority.xpValue
    }
}

enum TaskCategory: String, Codable, CaseIterable {
    case general = "General"
    case safety = "Safety"
    case financial = "Financial"
    case recovery = "Recovery"
    case community = "Community"
    case preparation = "Preparation"
    
    var icon: String {
        switch self {
        case .general: return "circle.fill"
        case .safety: return "shield.fill"
        case .financial: return "dollarsign.circle.fill"
        case .recovery: return "wrench.and.screwdriver.fill"
        case .community: return "person.2.fill"
        case .preparation: return "checklist"
        }
    }
    
    var color: Color {
        switch self {
        case .general: return .gray
        case .safety: return .red
        case .financial: return .green
        case .recovery: return .blue
        case .community: return .purple
        case .preparation: return .orange
        }
    }
}

enum TaskPriority: String, Codable, CaseIterable {
    case high = "High"
    case medium = "Medium"
    case low = "Low"
    
    var color: Color {
        switch self {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }
    
    var xpValue: Int {
        switch self {
        case .high: return 50
        case .medium: return 25
        case .low: return 10
        }
    }
}

// MARK: - Achievement System
struct Achievement: Identifiable, Codable {
    let id: UUID
    let title: String
    let description: String
    let icon: String
    let xpReward: Int
    var isUnlocked: Bool
    var unlockedDate: Date?
    
    init(title: String, description: String, icon: String, xpReward: Int) {
        self.id = UUID()
        self.title = title
        self.description = description
        self.icon = icon
        self.xpReward = xpReward
        self.isUnlocked = false
        self.unlockedDate = nil
    }
}

// MARK: - User Progress
struct UserProgress: Codable {
    var totalXP: Int = 0
    var level: Int = 1
    var tasksCompleted: Int = 0
    var currentStreak: Int = 0
    var longestStreak: Int = 0
    var lastActivityDate: Date?
    var achievements: [Achievement] = []
    
    var xpToNextLevel: Int {
        return (level * 100) - totalXP
    }
    
    var levelProgress: Double {
        let currentLevelXP = (level - 1) * 100
        let nextLevelXP = level * 100
        let progress = Double(totalXP - currentLevelXP) / Double(nextLevelXP - currentLevelXP)
        return min(max(progress, 0), 1)
    }
}

struct MilestoneProgress {
    let current: Int
    let target: Int
    let category: TaskCategory?
    var fraction: Double { min(1, Double(current) / Double(max(1, target))) }
    var remaining: Int { max(0, target - current) }
    var label: String { "\(min(current, target)) of \(target)" }
}

private struct TaskCompletionCredit: Codable {
    let id: UUID
    let category: TaskCategory
}

// MARK: - Shared Task Manager
class TaskManager: ObservableObject {
    static let shared = TaskManager()
    private let storage: UserDefaults
    private var credits: [TaskCompletionCredit] = []
    @Published var focusCategory: TaskCategory?

    
    @Published var tasks: [RecoveryTask] = []
    @Published var userProgress = UserProgress()
    @Published var showing3DAchievements = false
    
    private let defaultTasks = [
        RecoveryTask(title: "Turn off gas and electricity", priority: .high, category: .safety),
        RecoveryTask(title: "Document damage with photos", priority: .high, category: .recovery),
        RecoveryTask(title: "Contact your insurance provider", priority: .high, category: .financial),
        RecoveryTask(title: "Clean and disinfect flooded areas", priority: .medium, category: .recovery),
        RecoveryTask(title: "Seek mental health support", priority: .medium, category: .recovery),
        RecoveryTask(title: "Contact local aid services", priority: .medium, category: .community)
    ]
    
    private let defaultAchievements = [
        Achievement(title: "First Steps", description: "Complete your first task", icon: "star.fill", xpReward: 25),
        Achievement(title: "Safety First", description: "Complete 5 safety tasks", icon: "shield.fill", xpReward: 100),
        Achievement(title: "Financial Wizard", description: "Complete 5 financial tasks", icon: "dollarsign.circle.fill", xpReward: 100),
        Achievement(title: "Recovery Master", description: "Complete 10 recovery tasks", icon: "wrench.and.screwdriver.fill", xpReward: 200),
        Achievement(title: "Community Helper", description: "Complete 5 community tasks", icon: "person.2.fill", xpReward: 150),
        Achievement(title: "Streak Master", description: "Complete tasks for 7 days straight", icon: "flame.fill", xpReward: 300),
        Achievement(title: "Flood Warrior", description: "Complete 25 total tasks", icon: "trophy.fill", xpReward: 500),
        Achievement(title: "Recovery Legend", description: "Complete 50 total tasks", icon: "crown.fill", xpReward: 1000)
    ]
    
    init(storage: UserDefaults = .standard) {
        self.storage = storage
        loadTasks()
        loadProgress()
        if let data = storage.data(forKey: "taskCompletionCredits"),
           let stored = try? JSONDecoder().decode([TaskCompletionCredit].self, from: data) {
            credits = stored
        } else {
            // Preserve existing rewards while protecting completed tasks against repeat credit.
            credits = tasks.filter { $0.isCompleted }.map { TaskCompletionCredit(id: $0.id, category: $0.category) }
            saveCredits()
        }
    }

    private func saveCredits() {
        if let data = try? JSONEncoder().encode(credits) { storage.set(data, forKey: "taskCompletionCredits") }
    }

    func progress(for achievement: Achievement) -> MilestoneProgress {
        switch achievement.title {
        case "First Steps": return MilestoneProgress(current: userProgress.tasksCompleted, target: 1, category: nil)
        case "Safety First": return MilestoneProgress(current: credits.filter { $0.category == .safety }.count, target: 5, category: .safety)
        case "Financial Wizard": return MilestoneProgress(current: credits.filter { $0.category == .financial }.count, target: 5, category: .financial)
        case "Recovery Master": return MilestoneProgress(current: credits.filter { $0.category == .recovery }.count, target: 10, category: .recovery)
        case "Community Helper": return MilestoneProgress(current: credits.filter { $0.category == .community }.count, target: 5, category: .community)
        case "Streak Master": return MilestoneProgress(current: achievement.isUnlocked ? max(userProgress.longestStreak, 7) : activeStreak, target: 7, category: nil)
        case "Flood Warrior": return MilestoneProgress(current: userProgress.tasksCompleted, target: 25, category: nil)
        case "Recovery Legend": return MilestoneProgress(current: userProgress.tasksCompleted, target: 50, category: nil)
        default: return MilestoneProgress(current: achievement.isUnlocked ? 1 : 0, target: 1, category: nil)
        }
    }

    var nextAchievement: Achievement? {
        let pending = tasks.filter { !$0.isCompleted }
        func actionable(_ achievement: Achievement) -> Bool {
            guard achievement.title != "Streak Master" else { return false }
            let category = progress(for: achievement).category
            return pending.contains { category == nil || $0.category == category }
        }
        return userProgress.achievements.enumerated().filter { !$0.element.isUnlocked }.sorted { lhs, rhs in
            let a = lhs.element, b = rhs.element
            if actionable(a) != actionable(b) { return actionable(a) }
            let pa = progress(for: a), pb = progress(for: b)
            if pa.fraction != pb.fraction { return pa.fraction > pb.fraction }
            if pa.target != pb.target { return pa.target < pb.target }
            return lhs.offset < rhs.offset
        }.first?.element
    }

    var activeStreak: Int {
        guard let date = userProgress.lastActivityDate else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: date), to: Calendar.current.startOfDay(for: Date())).day ?? 0
        return days <= 1 ? userProgress.currentStreak : 0
    }

    
    func addTask(_ title: String, priority: TaskPriority = .medium, category: TaskCategory = .general) {
        let newTask = RecoveryTask(title: title, priority: priority, category: category)
        tasks.append(newTask)
        saveTasks()
    }
    
    func removeTask(withId id: UUID) {
        tasks.removeAll { $0.id == id }
        saveTasks()
    }
    
    func removeTask(withTitle title: String) {
        tasks.removeAll { $0.title.lowercased().contains(title.lowercased()) }
        saveTasks()
    }
    
    func toggleTask(withId id: UUID) {
        if let index = tasks.firstIndex(where: { $0.id == id }) {
            let wasCompleted = tasks[index].isCompleted
            tasks[index].isCompleted.toggle()
            saveTasks()
            
            if tasks[index].isCompleted && !wasCompleted && !credits.contains(where: { $0.id == id }) {
                credits.append(TaskCompletionCredit(id: id, category: tasks[index].category))
                saveCredits()
                userProgress.tasksCompleted += 1
                awardXP(tasks[index].xpValue)
                updateStreak()
                checkAchievements()
                
                let checklistEnabled = storage.bool(forKey: "enableChecklistNotifications")
                if checklistEnabled {
                    NotificationManager.shared.scheduleChecklistReminder(
                        afterSeconds: 5,
                        title: "Task Completed! +\(tasks[index].xpValue) XP",
                        body: "Great job completing: \"\(tasks[index].title)\""
                    )
                }
            }
        }
    }
    
    // MARK: - Gamification Methods
    private func awardXP(_ xp: Int) {
        userProgress.totalXP += xp
        // Trophy bonuses change XP, never the number of completed tasks.
        // Check for level up
        let newLevel = (userProgress.totalXP / 100) + 1
        if newLevel > userProgress.level {
            userProgress.level = newLevel
            // Level up notification could go here
        }
        
        saveProgress()
    }
    
    private func updateStreak() {
        let today = Calendar.current.startOfDay(for: Date())
        let lastActivity = userProgress.lastActivityDate
        
        if let lastActivity = lastActivity {
            let lastActivityDay = Calendar.current.startOfDay(for: lastActivity)
            let daysBetween = Calendar.current.dateComponents([.day], from: lastActivityDay, to: today).day ?? 0
            
            if daysBetween == 1 {
                // Consecutive day
                userProgress.currentStreak += 1
            } else if daysBetween > 1 {
                // Streak broken
                userProgress.currentStreak = 1
            }
            // If daysBetween == 0, it's the same day, don't change streak
        } else {
            // First activity
            userProgress.currentStreak = 1
        }
        
        userProgress.longestStreak = max(userProgress.longestStreak, userProgress.currentStreak)
        userProgress.lastActivityDate = today
        saveProgress()
    }
    
    private func checkAchievements() {
        for i in userProgress.achievements.indices where !userProgress.achievements[i].isUnlocked {
            let milestone = progress(for: userProgress.achievements[i])
            if milestone.current >= milestone.target {
                // Keep identity stable so navigation, transitions and earned dates remain intact.
                userProgress.achievements[i].isUnlocked = true
                userProgress.achievements[i].unlockedDate = Date()
                awardXP(userProgress.achievements[i].xpReward)
            }
        }
        
        saveProgress()
    }
    
    private func saveProgress() {
        if let data = try? JSONEncoder().encode(userProgress) {
            storage.set(data, forKey: "userProgress")
        }
    }
    
    private func loadProgress() {
        if let data = storage.data(forKey: "userProgress"),
           let progress = try? JSONDecoder().decode(UserProgress.self, from: data) {
            userProgress = progress
        } else {
            // Initialize with default achievements
            userProgress.achievements = defaultAchievements
            saveProgress()
        }
    }
    
    func updateTaskPriority(withId id: UUID, priority: TaskPriority) {
        if let index = tasks.firstIndex(where: { $0.id == id }) {
            tasks[index].priority = priority
            tasks[index].xpValue = priority.xpValue
            saveTasks()
        }
    }
    
    private func loadTasks() {
        if let data = storage.data(forKey: "recoveryTasks"),
           let decodedTasks = try? JSONDecoder().decode([RecoveryTask].self, from: data) {
            tasks = decodedTasks
        } else {
            tasks = defaultTasks
            saveTasks()
        }
    }
    
    private func saveTasks() {
        if let encoded = try? JSONEncoder().encode(tasks) {
            storage.set(encoded, forKey: "recoveryTasks")
        }
    }
    
    func resetToDefault() {
        tasks = defaultTasks
        saveTasks()
    }
}

// MARK: - RecoveryToolkitView
struct RecoveryToolkitView: View {
    @StateObject private var taskManager = TaskManager.shared
    @State private var showingAddTask = false
    @State private var showingBeacon = false
    @State private var showingJournal = false
    @State private var newTaskTitle = ""
    @State private var newTaskPriority: TaskPriority = .medium
    @State private var newTaskCategory: TaskCategory = .general
    @State private var showingTaskDetail: RecoveryTask?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    BeaconEntryCard { showingBeacon = true }.padding(.bottom, 18)
                    GamificationPanel().padding(.bottom, 22)
                    HStack(alignment: .firstTextBaseline) {
                        Text("One thing at a time").font(AppType.heading(22))
                        Spacer()
                        Button { newTaskCategory = taskManager.focusCategory ?? .general; showingAddTask = true } label: {
                            Image(systemName: "plus").font(.headline).frame(width: 44, height: 44)
                                .background(AppPalette.accentSurface, in: Circle())
                        }.accessibilityLabel("Add a recovery task")
                    }.padding(.bottom, 12)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            categoryChip(nil)
                            ForEach(TaskCategory.allCases.filter { category in taskManager.tasks.contains { $0.category == category } || taskManager.focusCategory == category }, id: \.self) { category in
                                categoryChip(category)
                            }
                        }.padding(.vertical, 2)
                    }.padding(.bottom, 18)
                    if let category = taskManager.focusCategory, !taskManager.tasks.contains(where: { $0.category == category }) {
                        Text("No " + category.rawValue.lowercased() + " tasks yet. Add one below to begin.")
                            .font(AppType.body(14)).padding(.vertical, 14)
                    }
                    Group {
                    ForEach(taskManager.tasks.filter { taskManager.focusCategory == nil || $0.category == taskManager.focusCategory }.sorted(by: sortTasks)) { task in
                        HStack(spacing: 14) {
                            Button { withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { taskManager.toggleTask(withId: task.id) } } label: {
                                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.system(.title2, design: .default)).foregroundStyle(task.isCompleted ? AppPalette.green : AppPalette.accent)
                                    .contentTransition(.symbolEffect(.replace))
                                    .frame(width: 44, height: 44)
                            }.buttonStyle(.borderless).accessibilityLabel(task.isCompleted ? "Mark incomplete" : "Complete task")
                            Button { showingTaskDetail = task } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(task.title).font(AppType.label(16)).foregroundStyle(AppPalette.ink)
                                        .strikethrough(task.isCompleted)
                                    HStack(spacing: 6) {
                                        Image(systemName: task.category.icon).foregroundStyle(AppPalette.blue)
                                        Text(task.isCompleted ? "Completed" : task.category.rawValue + " · " + task.priority.rawValue.lowercased())
                                        Spacer()
                                        if !task.isCompleted { Text("+\(task.xpValue) XP").fontWeight(.semibold).foregroundStyle(AppPalette.accent) }
                                    }.font(AppType.body(11)).foregroundStyle(AppPalette.ink.opacity(0.75))
                                }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6)
                            }.buttonStyle(.plain)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 12)
                        .background(AppPalette.surface, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(alignment: .leading) { Capsule().fill(task.isCompleted ? AppPalette.green : AppPalette.accent.opacity(task.priority == .high ? 1 : 0.35)).frame(width: 3, height: 30) }
                        .padding(.bottom, 10)
                    }
                    Button { newTaskCategory = taskManager.focusCategory ?? .general; showingAddTask = true } label: { Label("Add a task", systemImage: "plus").font(.system(.subheadline, design: .monospaced)).padding(.vertical, 18) }
                    }
                }.padding(20)
            }.background(AppPalette.paper)
            .tint(AppPalette.accent)
            .sensoryFeedback(.success, trigger: taskManager.userProgress.tasksCompleted)
            .navigationTitle("Recovery")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingJournal = true } label: { Image(systemName: "square.and.pencil") }
                        .accessibilityLabel("Open offline recovery journal")
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Add Task") { newTaskCategory = taskManager.focusCategory ?? .general; showingAddTask = true }
                        Button("Reset to Default") { taskManager.resetToDefault() }
                    } label: {
                        Label("Options", systemImage: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingJournal) { RecoveryJournalView() }
            .sheet(isPresented: $showingBeacon) { RootsBeaconView() }
            .sheet(isPresented: $showingAddTask) {
                AddTaskSheet(taskTitle: $newTaskTitle, taskPriority: $newTaskPriority, taskCategory: $newTaskCategory) {
                    taskManager.addTask(newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines), priority: newTaskPriority, category: newTaskCategory)
                    newTaskTitle = ""
                    newTaskPriority = .medium
                }
            }
            .sheet(item: $showingTaskDetail) { task in
                TaskDetailSheet(task: task,
                                onPriorityChange: { taskManager.updateTaskPriority(withId: task.id, priority: $0) },
                                onDelete: {
                                    taskManager.removeTask(withId: task.id)
                                    showingTaskDetail = nil
                                })
            }
        }
    }
    
    private func categoryChip(_ category: TaskCategory?) -> some View {
        let selected = taskManager.focusCategory == category
        let count = taskManager.tasks.filter { !($0.isCompleted) && (category == nil || $0.category == category) }.count
        return Button { withAnimation(.easeInOut(duration: 0.2)) { taskManager.focusCategory = category } } label: {
            HStack(spacing: 6) {
                Text(category?.rawValue ?? "All tasks")
                Text("\(count)").opacity(0.65)
            }.font(AppType.label(12)).padding(.horizontal, 14).frame(minHeight: 40)
                .foregroundStyle(selected ? AppPalette.paper : AppPalette.ink)
                .background(selected ? AppPalette.accent : AppPalette.surface, in: Capsule())
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func sortTasks(_ t1: RecoveryTask, _ t2: RecoveryTask) -> Bool {
        if t1.isCompleted != t2.isCompleted {
            return !t1.isCompleted
        }
        let order: [TaskPriority] = [.high, .medium, .low]
        return (order.firstIndex(of: t1.priority) ?? 0) < (order.firstIndex(of: t2.priority) ?? 0)
    }
}

// MARK: - ProgressOverview
struct ProgressOverview: View {
    let tasks: [RecoveryTask]
    
    private var completedCount: Int {
        tasks.filter { $0.isCompleted }.count
    }
    
    private var progress: Double {
        guard !tasks.isEmpty else { return 0 }
        return Double(completedCount) / Double(tasks.count)
    }
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Progress").font(.system(.headline, design: .default))
                Spacer()
                Text("\(completedCount) of \(tasks.count) completed")
                    .font(.system(.subheadline, design: .default))
                    .foregroundColor(AppPalette.ink)
            }
            
            ProgressView(value: progress)
                .progressViewStyle(.linear)
            
            if completedCount == tasks.count && !tasks.isEmpty {
                Text("🎉 All tasks completed! Great job!")
                    .font(.system(.subheadline, design: .default))
                    .foregroundColor(AppPalette.ink)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
        
    }
}

// MARK: - TaskRow
struct TaskRow: View {
    let task: RecoveryTask
    let onToggle: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(task.isCompleted ? .green : .gray)
            }
            .buttonStyle(.plain)
            
            VStack(alignment: .leading) {
                Text(task.title)
                    .strikethrough(task.isCompleted)
                    .foregroundColor(task.isCompleted ? .secondary : .primary)
                
                HStack {
                    Text(task.priority.rawValue)
                        .font(.system(.caption, design: .monospaced))
                        .padding(4)
                        .background(task.priority.color.opacity(0.2))
                        .foregroundColor(task.priority.color)
                        .cornerRadius(2)
        .overlay(RoundedRectangle(cornerRadius: 2).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                    
                    Spacer()
                    Text(task.dateAdded, style: .date)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(AppPalette.ink)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - AddTaskSheet
struct AddTaskSheet: View {
    @Binding var taskTitle: String
    @Binding var taskPriority: TaskPriority
    @Binding var taskCategory: TaskCategory
    let onAdd: () -> Void
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Task") { TextField("What needs to be done?", text: $taskTitle, axis: .vertical) }
                Section("Category") {
                    Picker("Category", selection: $taskCategory) {
                        ForEach(TaskCategory.allCases, id: \.self) { Label($0.rawValue, systemImage: $0.icon).tag($0) }
                    }
                }
                Section("Priority") {
                    Picker("Priority", selection: $taskPriority) {
                        ForEach(TaskPriority.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                }
            }
            .navigationTitle("New task").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { presentationMode.wrappedValue.dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { onAdd(); presentationMode.wrappedValue.dismiss() }
                        .disabled(taskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }.tint(AppPalette.accent)
        }
    }
}

// MARK: - TaskDetailSheet
struct TaskDetailSheet: View {
    let task: RecoveryTask
    let onPriorityChange: (TaskPriority) -> Void
    let onDelete: () -> Void
    @Environment(\.presentationMode) var presentationMode
    @State private var selectedPriority: TaskPriority
    
    init(task: RecoveryTask, onPriorityChange: @escaping (TaskPriority) -> Void, onDelete: @escaping () -> Void) {
        self.task = task
        self.onPriorityChange = onPriorityChange
        self.onDelete = onDelete
        self._selectedPriority = State(initialValue: task.priority)
    }
    
    var body: some View {
        VStack {
            Form {
                Section(header: Text("Details")) {
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(task.isCompleted ? "Completed" : "Pending")
                            .foregroundColor(task.isCompleted ? .green : .orange)
                    }
                    
                    HStack {
                        Text("Date Added")
                        Spacer()
                        Text(task.dateAdded, style: .date)
                    }
                }
                
                Section(header: Text("Priority")) {
                    Picker("Priority", selection: $selectedPriority) {
                        ForEach(TaskPriority.allCases, id: \.self) {
                            Text($0.rawValue).tag($0)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section {
                    Button("Delete Task", role: .destructive) {
                        onDelete()
                    }
                }
            }
            
            HStack {
                Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                }
                Spacer()
                Button("Save") {
                    if selectedPriority != task.priority {
                        onPriorityChange(selectedPriority)
                    }
                    presentationMode.wrappedValue.dismiss()
                }
            }
            .padding()
        }
        .frame(maxWidth: .infinity)
    }
}
