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

// MARK: - Shared Task Manager
class TaskManager: ObservableObject {
    static let shared = TaskManager()
    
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
    
    init() {
        loadTasks()
        loadProgress()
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
            
            if tasks[index].isCompleted && !wasCompleted {
                // Award XP and check achievements
                awardXP(tasks[index].xpValue)
                checkAchievements()
                updateStreak()
                
                let checklistEnabled = UserDefaults.standard.bool(forKey: "enableChecklistNotifications")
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
        userProgress.tasksCompleted += 1
        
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
        let completedTasks = tasks.filter { $0.isCompleted }
        let safetyTasks = completedTasks.filter { $0.category == .safety }
        let financialTasks = completedTasks.filter { $0.category == .financial }
        let recoveryTasks = completedTasks.filter { $0.category == .recovery }
        let communityTasks = completedTasks.filter { $0.category == .community }
        
        // Check each achievement
        for i in 0..<userProgress.achievements.count {
            if !userProgress.achievements[i].isUnlocked {
                var shouldUnlock = false
                
                switch userProgress.achievements[i].title {
                case "First Steps":
                    shouldUnlock = userProgress.tasksCompleted >= 1
                case "Safety First":
                    shouldUnlock = safetyTasks.count >= 5
                case "Financial Wizard":
                    shouldUnlock = financialTasks.count >= 5
                case "Recovery Master":
                    shouldUnlock = recoveryTasks.count >= 10
                case "Community Helper":
                    shouldUnlock = communityTasks.count >= 5
                case "Streak Master":
                    shouldUnlock = userProgress.currentStreak >= 7
                case "Flood Warrior":
                    shouldUnlock = userProgress.tasksCompleted >= 25
                case "Recovery Legend":
                    shouldUnlock = userProgress.tasksCompleted >= 50
                default:
                    break
                }
                
                if shouldUnlock {
                    userProgress.achievements[i] = Achievement(
                        title: userProgress.achievements[i].title,
                        description: userProgress.achievements[i].description,
                        icon: userProgress.achievements[i].icon,
                        xpReward: userProgress.achievements[i].xpReward
                    )
                    userProgress.achievements[i].isUnlocked = true
                    userProgress.achievements[i].unlockedDate = Date()
                    awardXP(userProgress.achievements[i].xpReward)
                }
            }
        }
        
        saveProgress()
    }
    
    private func saveProgress() {
        if let data = try? JSONEncoder().encode(userProgress) {
            UserDefaults.standard.set(data, forKey: "userProgress")
        }
    }
    
    private func loadProgress() {
        if let data = UserDefaults.standard.data(forKey: "userProgress"),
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
            saveTasks()
        }
    }
    
    private func loadTasks() {
        if let data = UserDefaults.standard.data(forKey: "recoveryTasks"),
           let decodedTasks = try? JSONDecoder().decode([RecoveryTask].self, from: data) {
            tasks = decodedTasks
        } else {
            tasks = defaultTasks
            saveTasks()
        }
    }
    
    private func saveTasks() {
        if let encoded = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(encoded, forKey: "recoveryTasks")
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
    @State private var newTaskTitle = ""
    @State private var newTaskPriority: TaskPriority = .medium
    @State private var showingTaskDetail: RecoveryTask?
    
    var body: some View {
        NavigationView {
            VStack {
                ProgressOverview(tasks: taskManager.tasks)
                
                // Gamification UI
                GamificationPanel()
                
                List {
                    ForEach(taskManager.tasks.sorted(by: sortTasks)) { task in
                        TaskRow(task: task) {
                            taskManager.toggleTask(withId: task.id)
                        }
                        .onTapGesture {
                            showingTaskDetail = task
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Delete", role: .destructive) {
                                taskManager.removeTask(withId: task.id)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("Recovery Toolkit")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Add Task") { showingAddTask = true }
                        Button("Reset to Default") { taskManager.resetToDefault() }
                    } label: {
                        Label("Options", systemImage: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingAddTask) {
                AddTaskSheet(taskTitle: $newTaskTitle, taskPriority: $newTaskPriority) {
                    taskManager.addTask(newTaskTitle, priority: newTaskPriority)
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
                Text("Progress").font(.headline)
                Spacer()
                Text("\(completedCount) of \(tasks.count) completed")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            ProgressView(value: progress)
                .progressViewStyle(.linear)
            
            if completedCount == tasks.count && !tasks.isEmpty {
                Text("🎉 All tasks completed! Great job!")
                    .font(.subheadline)
                    .foregroundColor(.green)
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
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
                        .font(.caption)
                        .padding(4)
                        .background(task.priority.color.opacity(0.2))
                        .foregroundColor(task.priority.color)
                        .cornerRadius(4)
                    
                    Spacer()
                    Text(task.dateAdded, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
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
    let onAdd: () -> Void
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        VStack {
            Form {
                TextField("Task description", text: $taskTitle)
                
                Picker("Priority", selection: $taskPriority) {
                    ForEach(TaskPriority.allCases, id: \.self) {
                        Text($0.rawValue).tag($0)
                    }
                }
                .pickerStyle(.segmented)
            }
            
            HStack {
                Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                }
                Spacer()
                Button("Add") {
                    onAdd()
                    presentationMode.wrappedValue.dismiss()
                }
                .disabled(taskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .frame(minWidth: 400)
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
        .frame(minWidth: 400)
    }
}
