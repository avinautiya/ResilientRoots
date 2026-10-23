import SwiftUI

// MARK: - Gamification Panel
struct GamificationPanel: View {
    @StateObject private var taskManager = TaskManager.shared
    @State private var showing3DAchievements = false
    
    var body: some View {
        VStack(spacing: 16) {
            // XP and Level Display
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Level \(taskManager.userProgress.level)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    
                    Text("\(taskManager.userProgress.totalXP) XP")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Streak: \(taskManager.userProgress.currentStreak) days")
                        .font(.subheadline)
                        .foregroundColor(.orange)
                    
                    Text("Tasks: \(taskManager.userProgress.tasksCompleted)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Level Progress Bar
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Next Level")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(taskManager.userProgress.xpToNextLevel) XP to go")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                ProgressView(value: taskManager.userProgress.levelProgress)
                    .progressViewStyle(LinearProgressViewStyle(tint: .blue))
            }
            
            // Achievement Button
            Button(action: {
                showing3DAchievements = true
            }) {
                HStack {
                    Image(systemName: "trophy.fill")
                        .foregroundColor(.yellow)
                    Text("View Achievements")
                        .fontWeight(.medium)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.1), Color.purple.opacity(0.1)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                )
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
        .padding(.horizontal)
        .sheet(isPresented: $showing3DAchievements) {
            AchievementRoom3DView(achievements: taskManager.userProgress.achievements)
        }
    }
}


