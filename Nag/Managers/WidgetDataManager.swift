//
//  WidgetDataManager.swift
//  Nag
//
//  Created by Michael Taylor on 11/30/25.
//




import Foundation
import WidgetKit

/// Manages data sharing between the main app and widgets
final class WidgetDataManager {
    
    static let shared = WidgetDataManager()
    
    /// App Group identifier - MUST match your App Group in Xcode
    private let appGroupID = "group.com.michaeltaylor.nag"
    
    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }
    
    private init() {}
    
    // MARK: - Data Sync
    
    /// Call this whenever reminders change (add, edit, delete, complete)
    func syncReminders(_ reminders: [Reminder]) {
        guard let defaults = sharedDefaults else {
            print("⚠️ Widget: Could not access App Group defaults")
            return
        }
        
        // Filter to active reminders only, sorted by date
        let activeReminders = reminders
            .filter { !$0.isCompleted }
            .sorted { $0.date < $1.date }
            .prefix(10) // Limit to 10 for widget performance
        
        // Convert to widget-friendly format
        let widgetReminders = activeReminders.map { reminder in
            WidgetReminderData(
                id: reminder.id,
                title: reminder.title,
                date: reminder.date,
                nagLevel: reminder.nagLevel,
                isCompleted: reminder.isCompleted
            )
        }
        
        // Encode and save
        if let data = try? JSONEncoder().encode(Array(widgetReminders)) {
            defaults.set(data, forKey: "widgetReminders")
        }
        
        // Determine knight mood based on reminders
        let mood = calculateKnightMood(from: Array(activeReminders))
        defaults.set(mood, forKey: "widgetKnightMood")
        
        // Sync other settings
        let settings = UserSettings.shared
        defaults.set(settings.knightName, forKey: "knightName")
        defaults.set(settings.streakCount, forKey: "streakCount")
        defaults.set(settings.isPro, forKey: "isPro")
        
        // Trigger widget refresh
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    /// Call this when user settings change (Pro status, knight name, etc.)
    func syncSettings() {
        guard let defaults = sharedDefaults else { return }
        
        let settings = UserSettings.shared
        defaults.set(settings.knightName, forKey: "knightName")
        defaults.set(settings.streakCount, forKey: "streakCount")
        defaults.set(settings.isPro, forKey: "isPro")
        
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    /// Call this when Pro status changes
    func syncProStatus(_ isPro: Bool) {
        guard let defaults = sharedDefaults else { return }
        defaults.set(isPro, forKey: "isPro")
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    // MARK: - Knight Mood Calculation
    
    private func calculateKnightMood(from reminders: [Reminder]) -> String {
        let now = Date()
        let overdue = reminders.filter { $0.date < now }
        let urgent = reminders.filter { $0.nagLevel >= 3 }
        let upcomingSoon = reminders.filter {
            $0.date > now && $0.date.timeIntervalSinceNow < 3600
        }
        
        if overdue.count > 3 || overdue.contains(where: { $0.nagLevel >= 3 }) {
            return "distressed"
        } else if !overdue.isEmpty {
            return "concerned"
        } else if !upcomingSoon.isEmpty || !urgent.isEmpty {
            return "alert"
        } else if reminders.isEmpty {
            return UserSettings.shared.streakCount >= 7 ? "proud" : "resting"
        } else {
            return "vigilant"
        }
    }
}

// MARK: - Widget Reminder Data (Codable)

struct WidgetReminderData: Codable {
    let id: UUID
    let title: String
    let date: Date
    let nagLevel: Int
    let isCompleted: Bool
}
