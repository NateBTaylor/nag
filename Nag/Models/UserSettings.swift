//
//  UserSettings.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation
import SwiftUI

/// Central store for all user preferences, persisted via AppStorage/UserDefaults
@Observable
final class UserSettings {
    
    // MARK: - Singleton
    static let shared = UserSettings()
    
    // MARK: - Storage Keys
    private enum Keys {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let knightName = "knightName"
        static let userName = "userName"
        static let defaultNagLevel = "defaultNagLevel"
        static let defaultNagInterval = "defaultNagInterval"
        static let quietHoursEnabled = "quietHoursEnabled"
        static let quietHoursStart = "quietHoursStart"
        static let quietHoursEnd = "quietHoursEnd"
        static let hapticsEnabled = "hapticsEnabled"
        static let soundEnabled = "soundEnabled"
        static let badgeEnabled = "badgeEnabled"
        static let streakCount = "streakCount"
        static let lastCompletionDate = "lastCompletionDate"
        static let totalCompletedReminders = "totalCompletedReminders"
        static let oathTakenDate = "oathTakenDate"
        static let knightCustomization = "knightCustomization"
        static let unlockedAchievements = "unlockedAchievements"
        static let isPro = "isPro"
    }
    
    // MARK: - Onboarding
    var hasCompletedOnboarding: Bool {
        get { UserDefaults.standard.bool(forKey: Keys.hasCompletedOnboarding) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.hasCompletedOnboarding) }
    }
    
    var oathTakenDate: Date? {
        get { UserDefaults.standard.object(forKey: Keys.oathTakenDate) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: Keys.oathTakenDate) }
    }
    
    // MARK: - Knight & User Identity
    var knightName: String {
        get { UserDefaults.standard.string(forKey: Keys.knightName) ?? "Sir Nags-a-Lot" }
        set { UserDefaults.standard.set(newValue, forKey: Keys.knightName) }
    }
    
    var userName: String {
        get { UserDefaults.standard.string(forKey: Keys.userName) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: Keys.userName) }
    }
    
    // MARK: - Default Reminder Settings
    var defaultNagLevel: Int {
        get { UserDefaults.standard.integer(forKey: Keys.defaultNagLevel) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.defaultNagLevel) }
    }
    
    /// Default interval in minutes (stored as minutes, not seconds)
    var defaultNagInterval: Int {
        get {
            let stored = UserDefaults.standard.integer(forKey: Keys.defaultNagInterval)
            return stored > 0 ? stored : 5 // Default 5 minutes
        }
        set { UserDefaults.standard.set(newValue, forKey: Keys.defaultNagInterval) }
    }
    
    // MARK: - Quiet Hours
    var quietHoursEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: Keys.quietHoursEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.quietHoursEnabled) }
    }
    
    /// Hour of day (0-23) when quiet hours start
    var quietHoursStart: Int {
        get {
            let stored = UserDefaults.standard.integer(forKey: Keys.quietHoursStart)
            return stored > 0 ? stored : 22 // Default 10 PM
        }
        set { UserDefaults.standard.set(newValue, forKey: Keys.quietHoursStart) }
    }
    
    /// Hour of day (0-23) when quiet hours end
    var quietHoursEnd: Int {
        get {
            let stored = UserDefaults.standard.integer(forKey: Keys.quietHoursEnd)
            return stored > 0 ? stored : 7 // Default 7 AM
        }
        set { UserDefaults.standard.set(newValue, forKey: Keys.quietHoursEnd) }
    }
    
    /// Check if current time is within quiet hours
    var isQuietHoursActive: Bool {
        guard quietHoursEnabled else { return false }
        
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: Date())
        
        if quietHoursStart < quietHoursEnd {
            // Simple case: e.g., 22-07 doesn't wrap
            return currentHour >= quietHoursStart || currentHour < quietHoursEnd
        } else {
            // Wrap case: e.g., 22-07 wraps around midnight
            return currentHour >= quietHoursStart || currentHour < quietHoursEnd
        }
    }
    
    // MARK: - Notification Preferences
    var hapticsEnabled: Bool {
        get {
            // Default to true if never set
            if UserDefaults.standard.object(forKey: Keys.hapticsEnabled) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: Keys.hapticsEnabled)
        }
        set { UserDefaults.standard.set(newValue, forKey: Keys.hapticsEnabled) }
    }
    
    var soundEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: Keys.soundEnabled) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: Keys.soundEnabled)
        }
        set { UserDefaults.standard.set(newValue, forKey: Keys.soundEnabled) }
    }
    
    var badgeEnabled: Bool {
        get {
            if UserDefaults.standard.object(forKey: Keys.badgeEnabled) == nil {
                return true
            }
            return UserDefaults.standard.bool(forKey: Keys.badgeEnabled)
        }
        set { UserDefaults.standard.set(newValue, forKey: Keys.badgeEnabled) }
    }
    
    // MARK: - Stats & Streaks
    var streakCount: Int {
        get { UserDefaults.standard.integer(forKey: Keys.streakCount) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.streakCount) }
    }
    
    var lastCompletionDate: Date? {
        get { UserDefaults.standard.object(forKey: Keys.lastCompletionDate) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: Keys.lastCompletionDate) }
    }
    
    var totalCompletedReminders: Int {
        get { UserDefaults.standard.integer(forKey: Keys.totalCompletedReminders) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.totalCompletedReminders) }
    }
    
    // MARK: - Pro Status
    var isPro: Bool {
        get { UserDefaults.standard.bool(forKey: Keys.isPro) }
        set {
            UserDefaults.standard.set(newValue, forKey: Keys.isPro)
            WidgetDataManager.shared.syncProStatus(newValue)
        }
    }
    
    // MARK: - Achievements
    var unlockedAchievements: Set<String> {
        get {
            let array = UserDefaults.standard.stringArray(forKey: Keys.unlockedAchievements) ?? []
            return Set(array)
        }
        set {
            UserDefaults.standard.set(Array(newValue), forKey: Keys.unlockedAchievements)
        }
    }
    
    // MARK: - Knight Customization
    var knightCustomization: KnightCustomization {
        get {
            guard let data = UserDefaults.standard.data(forKey: Keys.knightCustomization),
                  let customization = try? JSONDecoder().decode(KnightCustomization.self, from: data) else {
                return .default
            }
            return customization
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(data, forKey: Keys.knightCustomization)
            }
        }
    }
    
    // MARK: - Methods
    
    /// Record a completed reminder and update streak
    func recordCompletion() {
        totalCompletedReminders += 1
        
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let lastDate = lastCompletionDate {
            let lastDay = calendar.startOfDay(for: lastDate)
            let daysDiff = calendar.dateComponents([.day], from: lastDay, to: today).day ?? 0
            
            if daysDiff == 1 {
                // Consecutive day - increment streak
                streakCount += 1
            } else if daysDiff > 1 {
                // Streak broken - reset
                streakCount = 1
            }
            // If same day, don't change streak
        } else {
            // First completion ever
            streakCount = 1
        }
        
        lastCompletionDate = Date()
    }
    
    /// Check if streak is still active (completed something today or yesterday)
    var isStreakActive: Bool {
        guard let lastDate = lastCompletionDate else { return false }
        let calendar = Calendar.current
        let daysDiff = calendar.dateComponents([.day], from: lastDate, to: Date()).day ?? 0
        return daysDiff <= 1
    }
    
    /// Reset all settings to defaults
    func resetToDefaults() {
        let domain = Bundle.main.bundleIdentifier!
        UserDefaults.standard.removePersistentDomain(forName: domain)
        UserDefaults.standard.synchronize()
    }
    
    /// Unlock an achievement
    func unlockAchievement(_ achievement: Achievement) {
        var achievements = unlockedAchievements
        achievements.insert(achievement.rawValue)
        unlockedAchievements = achievements
    }
    
    /// Check if an achievement is unlocked
    func isAchievementUnlocked(_ achievement: Achievement) -> Bool {
        unlockedAchievements.contains(achievement.rawValue)
    }
}

// MARK: - Achievement Definitions

enum Achievement: String, CaseIterable, Identifiable {
    case firstQuest = "first_quest"
    case weekWarrior = "week_warrior"
    case centurion = "centurion"
    case earlyBird = "early_bird"
    case nightWatch = "night_watch"
    case cavalry = "cavalry"
    case perfectWeek = "perfect_week"
    case customizer = "customizer"
    case oathKeeper = "oath_keeper"
    case persistent = "persistent"
    case nuclear = "nuclear"
    case socialButterfly = "social_butterfly"
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .firstQuest: return "First Quest"
        case .weekWarrior: return "Week Warrior"
        case .centurion: return "Centurion"
        case .earlyBird: return "Early Bird"
        case .nightWatch: return "Night's Watch"
        case .cavalry: return "Call the Cavalry"
        case .perfectWeek: return "Perfect Week"
        case .customizer: return "Armorer"
        case .oathKeeper: return "Oath Keeper"
        case .persistent: return "Persistent"
        case .nuclear: return "Nuclear Option"
        case .socialButterfly: return "Social Butterfly"
        }
    }
    
    var description: String {
        switch self {
        case .firstQuest: return "Complete your first reminder"
        case .weekWarrior: return "Maintain a 7-day completion streak"
        case .centurion: return "Complete 100 reminders"
        case .earlyBird: return "Complete 10 reminders before 7am"
        case .nightWatch: return "Complete a reminder after midnight"
        case .cavalry: return "Successfully use the Buddy system"
        case .perfectWeek: return "Complete all reminders for 7 days"
        case .customizer: return "Customize your Knight"
        case .oathKeeper: return "Never snooze for 7 consecutive days"
        case .persistent: return "Use Nag Level 3+ ten times"
        case .nuclear: return "Set a Nag Level 4 reminder"
        case .socialButterfly: return "Add 3 accountability buddies"
        }
    }
    
    var icon: String {
        switch self {
        case .firstQuest: return "flag.fill"
        case .weekWarrior: return "flame.fill"
        case .centurion: return "shield.fill"
        case .earlyBird: return "sunrise.fill"
        case .nightWatch: return "moon.stars.fill"
        case .cavalry: return "figure.equestrian.sports"
        case .perfectWeek: return "crown.fill"
        case .customizer: return "paintbrush.fill"
        case .oathKeeper: return "hand.raised.fill"
        case .persistent: return "bell.badge.fill"
        case .nuclear: return "bolt.fill"
        case .socialButterfly: return "person.3.fill"
        }
    }
    
    /// Knight customization reward for this achievement
    var reward: String? {
        switch self {
        case .firstQuest: return "Squire's Helm"
        case .weekWarrior: return "Flame Crest"
        case .centurion: return "Centurion Plume"
        case .earlyBird: return "Dawn Shield"
        case .nightWatch: return "Shadow Cloak"
        case .cavalry: return "War Horse"
        case .perfectWeek: return "Golden Crown"
        case .customizer: return nil
        case .oathKeeper: return "Honor Banner"
        case .persistent: return "Iron Bell"
        case .nuclear: return "Nuclear Glow"
        case .socialButterfly: return "Alliance Banner"
        }
    }
}
