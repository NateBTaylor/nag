//
//  MascotManager.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation
import SwiftUI

/// Manages the Knight mascot's state, personality, and messaging
@Observable
final class MascotManager {
    
    // MARK: - Singleton
    static let shared = MascotManager()
    
    // MARK: - State
    var currentMood: KnightMood = .resting
    var currentMessage: String = ""
    var isAnimating: Bool = false
    
    // MARK: - Relationship Stats
    private(set) var relationshipLevel: Int = 1  // 1-10
    private(set) var trustScore: Int = 0
    
    private init() {
        updateMessage()
    }
    
    // MARK: - Knight Mood
    
    enum KnightMood: String, CaseIterable {
        case resting      // No active reminders, all is well
        case vigilant     // Reminders exist but none urgent
        case alert        // Reminder coming up soon
        case concerned    // Reminder is overdue
        case distressed   // Multiple overdue or high-priority overdue
        case relieved     // Just completed a task
        case proud        // On a streak or milestone
        case disappointed // Streak broken or snooze abuse
        case celebrating  // Achievement unlocked
        
        var emoji: String {
            switch self {
            case .resting: return "😌"
            case .vigilant: return "🧐"
            case .alert: return "⚔️"
            case .concerned: return "😟"
            case .distressed: return "😰"
            case .relieved: return "😊"
            case .proud: return "🏆"
            case .disappointed: return "😔"
            case .celebrating: return "🎉"
            }
        }
        
        var color: Color {
            switch self {
            case .resting: return .blue.opacity(0.6)
            case .vigilant: return .blue
            case .alert: return .orange
            case .concerned: return .orange
            case .distressed: return .red
            case .relieved: return .green
            case .proud: return .yellow
            case .disappointed: return .gray
            case .celebrating: return .purple
            }
        }
    }
    
    // MARK: - Update State
    
    /// Update Knight's mood based on current reminders
    func updateMood(for reminders: [Reminder]) {
        let now = Date()
        let active = reminders.filter { !$0.isCompleted }
        let overdue = active.filter { $0.date < now }
        let urgent = active.filter { $0.nagLevel >= 3 }
        let upcomingSoon = active.filter { 
            $0.date > now && $0.date.timeIntervalSinceNow < 3600 
        }
        
        let previousMood = currentMood
        
        // Determine mood based on state
        if overdue.count > 3 || overdue.contains(where: { $0.nagLevel >= 3 }) {
            currentMood = .distressed
        } else if !overdue.isEmpty {
            currentMood = .concerned
        } else if !upcomingSoon.isEmpty || !urgent.isEmpty {
            currentMood = .alert
        } else if active.isEmpty {
            // Check for pride conditions
            let settings = UserSettings.shared
            if settings.streakCount >= 7 {
                currentMood = .proud
            } else {
                currentMood = .resting
            }
        } else {
            currentMood = .vigilant
        }
        
        // Update message if mood changed
        if previousMood != currentMood {
            updateMessage()
            HapticManager.shared.knightStateChange()
        }
    }
    
    /// Trigger celebration for task completion
    func celebrate(for reminder: Reminder) {
        let previousMood = currentMood
        currentMood = .relieved
        
        // Generate completion-specific message
        currentMessage = completionMessage(for: reminder)
        
        // Trigger haptic
        HapticManager.shared.celebration()
        
        // Return to appropriate mood after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            if self?.currentMood == .relieved {
                self?.currentMood = previousMood == .relieved ? .vigilant : previousMood
                self?.updateMessage()
            }
        }
        
        // Update relationship
        trustScore += reminder.nagLevel + 1
        updateRelationshipLevel()
    }
    
    /// Handle achievement unlock
    func celebrateAchievement(_ achievement: Achievement) {
        currentMood = .celebrating
        currentMessage = achievementMessage(for: achievement)
        
        HapticManager.shared.achievementUnlock()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            self?.currentMood = .proud
            self?.updateMessage()
        }
    }
    
    /// Handle streak milestone
    func celebrateStreak(_ count: Int) {
        currentMood = .proud
        currentMessage = streakMessage(for: count)
        
        HapticManager.shared.streakMilestone(count: count)
    }
    
    /// Handle disappointment (streak broken, etc.)
    func expressDisappointment(reason: DisappointmentReason) {
        currentMood = .disappointed
        currentMessage = disappointmentMessage(for: reason)
        
        // Don't stay disappointed forever
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            if self?.currentMood == .disappointed {
                self?.currentMood = .vigilant
                self?.updateMessage()
            }
        }
    }
    
    enum DisappointmentReason {
        case streakBroken
        case tooManySnoozes
        case reminderIgnored
    }
    
    // MARK: - Message Generation
    
    func updateMessage() {
        currentMessage = moodMessage()
    }
    
    private func moodMessage() -> String {
        let knightName = UserSettings.shared.knightName
        let hour = Calendar.current.component(.hour, from: Date())
        let timeOfDay = timeOfDayGreeting(hour: hour)
        
        switch currentMood {
        case .resting:
            return [
                "All quiet on the front, my liege.",
                "Standing guard. Ready when you need me.",
                "The realm is at peace.",
                "Your duties are fulfilled. Rest well.",
                "\(timeOfDay). No quests await."
            ].randomElement()!
            
        case .vigilant:
            return [
                "Tasks lie ahead. We shall conquer them together.",
                "Your quests await, my liege.",
                "I watch over your duties with unwavering focus.",
                "The day holds purpose. I am ready.",
                "Steady and prepared for what comes."
            ].randomElement()!
            
        case .alert:
            return [
                "The hour approaches! Prepare yourself!",
                "To arms! A task draws near!",
                "Be ready, my liege. The moment is almost upon us.",
                "I sense urgency on the horizon.",
                "Steel yourself. Action will soon be required."
            ].randomElement()!
            
        case .concerned:
            return [
                "My liege, we have unfinished business.",
                "A task calls out for your attention!",
                "Do not forget your duties, I implore you.",
                "The quest remains incomplete. Please attend to it.",
                "I grow worried. A reminder awaits your action."
            ].randomElement()!
            
        case .distressed:
            return [
                "I cannot hold them back alone!",
                "Please, attend to your quests immediately!",
                "The kingdom needs you NOW!",
                "My liege! The situation grows dire!",
                "I've done all I can. Only you can act!"
            ].randomElement()!
            
        case .relieved:
            return [
                "Victory is ours!",
                "Well fought, my liege!",
                "Another quest complete!",
                "Your honor grows with each triumph.",
                "The realm is safer thanks to you."
            ].randomElement()!
            
        case .proud:
            return [
                "You inspire me, my liege.",
                "A true champion stands before me.",
                "Your dedication brings me great pride.",
                "The realm is fortunate to have you.",
                "I am honored to serve such a steadfast soul."
            ].randomElement()!
            
        case .disappointed:
            return [
                "I... understand. We all falter sometimes.",
                "The path is not always easy to walk.",
                "Tomorrow is another day, my liege.",
                "Even the greatest knights stumble.",
                "Do not lose heart. I remain by your side."
            ].randomElement()!
            
        case .celebrating:
            return [
                "HUZZAH! A great achievement!",
                "This calls for a feast!",
                "Your legend grows, my liege!",
                "The bards will sing of this day!",
                "Truly, a moment worthy of celebration!"
            ].randomElement()!
        }
    }
    
    private func completionMessage(for reminder: Reminder) -> String {
        let knightName = UserSettings.shared.knightName
        
        switch reminder.nagLevel {
        case 0:
            return [
                "Task complete. Well done.",
                "Another duty fulfilled.",
                "Simple, yet important. Good work."
            ].randomElement()!
            
        case 1:
            return [
                "You heeded my call! Excellent!",
                "Your attention brings me joy.",
                "Together, we prevail!"
            ].randomElement()!
            
        case 2:
            return [
                "You pushed through! I knew you had it in you!",
                "Persistence pays! Victory!",
                "Your determination is inspiring!"
            ].randomElement()!
            
        case 3:
            return [
                "Against all odds, you conquered this!",
                "A hard-fought battle, won!",
                "Your courage in facing this challenge is admirable!"
            ].randomElement()!
            
        case 4:
            return [
                "The cavalry was not needed after all! MAGNIFICENT!",
                "You rose to the ultimate challenge!",
                "A victory worthy of legend!",
                "I almost called for reinforcements, but you came through!"
            ].randomElement()!
            
        default:
            return "Quest complete!"
        }
    }
    
    private func achievementMessage(for achievement: Achievement) -> String {
        if let reward = achievement.reward {
            return "ACHIEVEMENT UNLOCKED: \(achievement.title)! You've earned the \(reward)!"
        } else {
            return "ACHIEVEMENT UNLOCKED: \(achievement.title)! \(achievement.description)"
        }
    }
    
    private func streakMessage(for count: Int) -> String {
        switch count {
        case 7:
            return "A full week! Your dedication shines like a beacon!"
        case 14:
            return "Two weeks of unwavering commitment! Remarkable!"
        case 30:
            return "A MONTH! You are truly a master of your domain!"
        case 50:
            return "FIFTY DAYS! Legends will be written about your discipline!"
        case 100:
            return "ONE HUNDRED DAYS! I am humbled to serve such greatness!"
        default:
            if count % 10 == 0 {
                return "\(count) days strong! Your streak is legendary!"
            } else {
                return "\(count) days and counting! Keep up the magnificent work!"
            }
        }
    }
    
    private func disappointmentMessage(for reason: DisappointmentReason) -> String {
        switch reason {
        case .streakBroken:
            return [
                "The streak... it has fallen. But we rebuild, together.",
                "A setback, yes. But not defeat. Rise again, my liege.",
                "Even the mightiest streak must eventually rest. A new one awaits."
            ].randomElement()!
            
        case .tooManySnoozes:
            return [
                "My liege, I grow concerned. Too many delays...",
                "The snooze button is not your ally in this battle.",
                "Postponement is the thief of progress."
            ].randomElement()!
            
        case .reminderIgnored:
            return [
                "The task remains... waiting.",
                "I called, but no answer came.",
                "A reminder unheeded is a duty deferred."
            ].randomElement()!
        }
    }
    
    private func timeOfDayGreeting(hour: Int) -> String {
        switch hour {
        case 5..<12:
            return "Good morning"
        case 12..<17:
            return "Good afternoon"
        case 17..<21:
            return "Good evening"
        default:
            return "The night is quiet"
        }
    }
    
    // MARK: - Relationship
    
    private func updateRelationshipLevel() {
        // Level up every 50 trust points
        let newLevel = min(10, max(1, trustScore / 50 + 1))
        if newLevel > relationshipLevel {
            relationshipLevel = newLevel
            // Could trigger special messages or unlocks at certain levels
        }
    }
    
    // MARK: - Knight Speech Patterns
    
    /// Get a contextual greeting
    func greeting() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        let settings = UserSettings.shared
        
        var greeting = timeOfDayGreeting(hour: hour)
        
        if !settings.userName.isEmpty {
            greeting += ", \(settings.userName)"
        } else {
            greeting += ", my liege"
        }
        
        return greeting + "."
    }
    
    /// Get encouragement for creating a new reminder
    func newReminderEncouragement() -> String {
        return [
            "A new quest! I shall guard it with my life.",
            "Entrust this task to me. I will not let you forget.",
            "Another duty added to our charge. Consider it protected.",
            "Your trust honors me. This reminder is safe with me."
        ].randomElement()!
    }
    
    /// Get message for when user opens app
    func welcomeBack() -> String {
        let settings = UserSettings.shared
        
        if settings.streakCount > 0 && settings.isStreakActive {
            return "Welcome back! \(settings.streakCount)-day streak and counting!"
        } else {
            return greeting() + " " + moodMessage()
        }
    }
}
