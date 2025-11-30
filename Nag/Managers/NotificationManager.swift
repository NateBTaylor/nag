//
//  NotificationManager.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation
import UserNotifications
import SwiftUI

/// The core notification engine that powers Nag's escalating reminder system.
/// Handles permission requests, notification scheduling, and escalation sequences.
@Observable
final class NotificationManager: NSObject {
    
    // MARK: - Singleton
    static let shared = NotificationManager()
    
    // MARK: - Published State
    var authorizationStatus: UNAuthorizationStatus = .notDetermined
    var pendingNotificationCount: Int = 0
    
    // MARK: - Constants
    /// iOS limits apps to 64 pending notifications - we must be strategic
    private let maxPendingNotifications = 64
    
    // MARK: - Escalation Schedules
    /// Defines the notification intervals (in seconds) for each nag level
    /// These create the "escalating pressure" that makes Nag unique
    struct EscalationSchedule {
        let tier: Int
        let intervals: [TimeInterval]
        let sounds: [UNNotificationSound]
        let titles: [String]
        
        static func schedule(for level: Int, knightName: String) -> EscalationSchedule {
            switch level {
            case 0: // WHISPER - Single notification
                return EscalationSchedule(
                    tier: 0,
                    intervals: [0],
                    sounds: [.default],
                    titles: ["Reminder"]
                )
                
            case 1: // NUDGE - Gentle persistence
                return EscalationSchedule(
                    tier: 1,
                    intervals: [0, 300, 300, 600, 600], // 0, 5min, 5min, 10min, 10min
                    sounds: [.default, .default, .default, .default, .default],
                    titles: [
                        "\(knightName) reminds you:",
                        "\(knightName) gently nudges:",
                        "\(knightName) checks in:",
                        "\(knightName) hasn't forgotten:",
                        "\(knightName) persists:"
                    ]
                )
                
            case 2: // INSIST - Accelerating urgency
                return EscalationSchedule(
                    tier: 2,
                    intervals: [0, 180, 120, 60, 60, 60], // Accelerating
                    sounds: [
                        .default,
                        .default,
                        UNNotificationSound(named: UNNotificationSoundName("insist.caf")),
                        UNNotificationSound(named: UNNotificationSoundName("insist.caf")),
                        UNNotificationSound(named: UNNotificationSoundName("urgent.caf")),
                        UNNotificationSound(named: UNNotificationSoundName("urgent.caf"))
                    ],
                    titles: [
                        "\(knightName) calls to you:",
                        "\(knightName) raises voice:",
                        "\(knightName) INSISTS:",
                        "⚠️ \(knightName) won't relent:",
                        "⚠️ \(knightName) demands action:",
                        "🚨 \(knightName) will NOT be ignored:"
                    ]
                )
                
            case 3: // ALARM - Critical, hard to ignore
                return EscalationSchedule(
                    tier: 3,
                    intervals: [0, 60, 45, 30, 30, 30, 30], // Aggressive
                    sounds: [
                        .default,
                        UNNotificationSound(named: UNNotificationSoundName("alert.caf")),
                        UNNotificationSound(named: UNNotificationSoundName("alert.caf")),
                        UNNotificationSound(named: UNNotificationSoundName("alarm.caf")),
                        UNNotificationSound(named: UNNotificationSoundName("alarm.caf")),
                        UNNotificationSound(named: UNNotificationSoundName("alarm.caf")),
                        .defaultCritical
                    ],
                    titles: [
                        "🔔 \(knightName) sounds the alarm:",
                        "🚨 \(knightName) calls urgently:",
                        "🚨 \(knightName) DEMANDS attention:",
                        "⛔️ \(knightName) will NOT stop:",
                        "🆘 \(knightName) is RELENTLESS:",
                        "☢️ \(knightName) goes NUCLEAR:",
                        "💀 FINAL WARNING from \(knightName):"
                    ]
                )
                
            case 4: // CAVALRY - Maximum + buddy notification
                return EscalationSchedule(
                    tier: 4,
                    intervals: [0, 60, 30, 30, 30], // Then buddy gets texted
                    sounds: [
                        .default,
                        UNNotificationSound(named: UNNotificationSoundName("alarm.caf")),
                        .defaultCritical,
                        .defaultCritical,
                        .defaultCritical
                    ],
                    titles: [
                        "🐎 \(knightName) mounts up:",
                        "🚨 \(knightName) charges:",
                        "⚔️ \(knightName) calls the CAVALRY:",
                        "🏰 \(knightName) summons reinforcements:",
                        "📯 \(knightName) signals your ALLY!"
                    ]
                )
                
            default:
                return schedule(for: 0, knightName: knightName)
            }
        }
    }
    
    // MARK: - Initialization
    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        Task {
            await refreshAuthorizationStatus()
            await updatePendingCount()
        }
    }
    
    // MARK: - Permission Handling
    
    /// Request notification permissions with full feature set
    func requestAuthorization() async -> Bool {
        do {
            let options: UNAuthorizationOptions = [
                .alert,
                .sound,
                .badge,
                .criticalAlert,  // Requires entitlement
                .providesAppNotificationSettings
            ]
            
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: options)
            
            await refreshAuthorizationStatus()
            
            if granted {
                await registerNotificationCategories()
            }
            
            return granted
        } catch {
            print("❌ Notification authorization error: \(error)")
            return false
        }
    }
    
    /// Check current authorization status
    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        await MainActor.run {
            self.authorizationStatus = settings.authorizationStatus
        }
    }
    
    /// Register interactive notification categories with actions
    private func registerNotificationCategories() async {
        // Main reminder category with actions
        let completeAction = UNNotificationAction(
            identifier: "COMPLETE",
            title: "✓ Done",
            options: [.foreground]
        )
        
        let snooze5Action = UNNotificationAction(
            identifier: "SNOOZE_5",
            title: "5 min",
            options: []
        )
        
        let snooze15Action = UNNotificationAction(
            identifier: "SNOOZE_15",
            title: "15 min",
            options: []
        )
        
        let snooze1hrAction = UNNotificationAction(
            identifier: "SNOOZE_60",
            title: "1 hour",
            options: []
        )
        
        let reminderCategory = UNNotificationCategory(
            identifier: "REMINDER",
            actions: [completeAction, snooze5Action, snooze15Action, snooze1hrAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        
        // Escalated reminder (fewer snooze options - we mean business)
        let escalatedCategory = UNNotificationCategory(
            identifier: "REMINDER_ESCALATED",
            actions: [completeAction, snooze5Action],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        
        // Cavalry alert (buddy notification pending)
        let cavalryCategory = UNNotificationCategory(
            identifier: "REMINDER_CAVALRY",
            actions: [completeAction],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        
        UNUserNotificationCenter.current().setNotificationCategories([
            reminderCategory,
            escalatedCategory,
            cavalryCategory
        ])
    }
    
    // MARK: - Notification Scheduling
    
    /// Schedule the full escalation sequence for a reminder
    func scheduleReminder(_ reminder: Reminder, knightName: String = "Your Knight") async {
        // Cancel any existing notifications for this reminder
        await cancelNotifications(for: reminder.id)
        
        // Don't schedule if already completed
        guard !reminder.isCompleted else { return }
        
        // Don't schedule if date is in the past (beyond a small buffer)
        let fireDate = reminder.date
        guard fireDate.timeIntervalSinceNow > -60 else {
            print("⚠️ Reminder date is in the past, skipping: \(reminder.title)")
            return
        }
        
        let schedule = EscalationSchedule.schedule(for: reminder.nagLevel, knightName: knightName)
        var cumulativeDelay: TimeInterval = 0
        
        for (index, interval) in schedule.intervals.enumerated() {
            cumulativeDelay += interval
            
            let triggerDate = fireDate.addingTimeInterval(cumulativeDelay)
            
            // Don't schedule notifications in the past
            guard triggerDate > Date() else { continue }
            
            let content = UNMutableNotificationContent()
            content.title = schedule.titles[index]
            content.body = reminder.title
            content.sound = schedule.sounds[index]
            content.badge = NSNumber(value: await getBadgeCount() + 1)
            content.threadIdentifier = reminder.id.uuidString
            content.interruptionLevel = interruptionLevel(for: reminder.nagLevel, step: index)
            
            // Set category based on escalation state
            if reminder.nagLevel >= 4 && index >= schedule.intervals.count - 1 {
                content.categoryIdentifier = "REMINDER_CAVALRY"
            } else if index > 2 {
                content.categoryIdentifier = "REMINDER_ESCALATED"
            } else {
                content.categoryIdentifier = "REMINDER"
            }
            
            // User info for handling responses
            content.userInfo = [
                "reminderId": reminder.id.uuidString,
                "reminderTitle": reminder.title,
                "escalationStep": index,
                "nagLevel": reminder.nagLevel,
                "triggerBuddy": (reminder.nagLevel >= 4 && index >= schedule.intervals.count - 1)
            ]
            
            // Add note as subtitle if present
            if let note = reminder.note, !note.isEmpty {
                content.subtitle = note
            }
            
            // Create trigger
            let triggerInterval = triggerDate.timeIntervalSinceNow
            guard triggerInterval > 0 else { continue }
            
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: triggerInterval,
                repeats: false
            )
            
            let request = UNNotificationRequest(
                identifier: "\(reminder.id.uuidString)-\(index)",
                content: content,
                trigger: trigger
            )
            
            do {
                try await UNUserNotificationCenter.current().add(request)
                print("✅ Scheduled notification \(index + 1)/\(schedule.intervals.count) for '\(reminder.title)' at \(triggerDate)")
            } catch {
                print("❌ Failed to schedule notification: \(error)")
            }
        }
        
        await updatePendingCount()
    }
    
    /// Determine interruption level based on nag level and escalation step
    private func interruptionLevel(for nagLevel: Int, step: Int) -> UNNotificationInterruptionLevel {
        switch nagLevel {
        case 0:
            return .active
        case 1:
            return .active
        case 2:
            return step > 2 ? .timeSensitive : .active
        case 3:
            return step > 1 ? .critical : .timeSensitive
        case 4:
            return step > 0 ? .critical : .timeSensitive
        default:
            return .active
        }
    }
    
    /// Cancel all notifications for a specific reminder
    func cancelNotifications(for reminderId: UUID) async {
        let center = UNUserNotificationCenter.current()
        let pendingRequests = await center.pendingNotificationRequests()
        
        let idsToCancel = pendingRequests
            .filter { $0.identifier.hasPrefix(reminderId.uuidString) }
            .map { $0.identifier }
        
        center.removePendingNotificationRequests(withIdentifiers: idsToCancel)
        center.removeDeliveredNotifications(withIdentifiers: idsToCancel)
        
        print("🗑️ Cancelled \(idsToCancel.count) notifications for reminder \(reminderId)")
        await updatePendingCount()
    }
    
    /// Cancel all pending notifications
    func cancelAllNotifications() async {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        await updatePendingCount()
    }
    
    /// Reschedule a reminder with a new time (snooze)
    func snoozeReminder(_ reminder: Reminder, for minutes: Int, knightName: String = "Your Knight") async {
        // Update the reminder's date
        let newDate = Date().addingTimeInterval(TimeInterval(minutes * 60))
        reminder.date = newDate
        
        // Reschedule notifications
        await scheduleReminder(reminder, knightName: knightName)
        
        print("😴 Snoozed '\(reminder.title)' for \(minutes) minutes")
    }
    
    // MARK: - Badge Management
    
    func getBadgeCount() async -> Int {
        let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
        return delivered.count
    }
    
    func clearBadge() async {
        await MainActor.run {
            UNUserNotificationCenter.current().setBadgeCount(0)
        }
    }
    
    func updatePendingCount() async {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        await MainActor.run {
            self.pendingNotificationCount = pending.count
        }
    }
    
    // MARK: - Utility
    
    /// Get all pending notification requests (for debugging)
    func getPendingNotifications() async -> [UNNotificationRequest] {
        return await UNUserNotificationCenter.current().pendingNotificationRequests()
    }
    
    /// Check if we're approaching the iOS notification limit
    func isApproachingLimit() async -> Bool {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        return pending.count > maxPendingNotifications - 10
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension NotificationManager: UNUserNotificationCenterDelegate {
    
    /// Handle notification when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        // Show notifications even when app is open - this is intentional for Nag
        return [.banner, .sound, .badge, .list]
    }
    
    /// Handle notification actions (Complete, Snooze, etc.)
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        
        guard let reminderIdString = userInfo["reminderId"] as? String,
              let reminderId = UUID(uuidString: reminderIdString) else {
            print("❌ Could not extract reminder ID from notification")
            return
        }
        
        let actionIdentifier = response.actionIdentifier
        
        switch actionIdentifier {
        case "COMPLETE", UNNotificationDefaultActionIdentifier:
            // User tapped notification or hit Complete
            await handleCompletion(reminderId: reminderId)
            
        case "SNOOZE_5":
            await handleSnooze(reminderId: reminderId, minutes: 5)
            
        case "SNOOZE_15":
            await handleSnooze(reminderId: reminderId, minutes: 15)
            
        case "SNOOZE_60":
            await handleSnooze(reminderId: reminderId, minutes: 60)
            
        case UNNotificationDismissActionIdentifier:
            // User dismissed - do nothing, let escalation continue
            print("👋 User dismissed notification for \(reminderId)")
            
        default:
            print("⚠️ Unknown action: \(actionIdentifier)")
        }
        
        // Check if this should trigger buddy notification
        if let triggerBuddy = userInfo["triggerBuddy"] as? Bool, triggerBuddy {
            await triggerBuddyNotification(reminderId: reminderId, userInfo: userInfo)
        }
    }
    
    // MARK: - Action Handlers
    
    private func handleCompletion(reminderId: UUID) async {
        // Cancel remaining escalation notifications
        await cancelNotifications(for: reminderId)
        
        // Post notification for the app to handle the completion
        await MainActor.run {
            NotificationCenter.default.post(
                name: .reminderCompleted,
                object: nil,
                userInfo: ["reminderId": reminderId]
            )
        }
        
        print("✅ Marked reminder \(reminderId) as complete from notification")
    }
    
    private func handleSnooze(reminderId: UUID, minutes: Int) async {
        // Cancel current escalation
        await cancelNotifications(for: reminderId)
        
        // Post notification for the app to handle the snooze
        await MainActor.run {
            NotificationCenter.default.post(
                name: .reminderSnoozed,
                object: nil,
                userInfo: ["reminderId": reminderId, "minutes": minutes]
            )
        }
        
        print("😴 Snoozed reminder \(reminderId) for \(minutes) minutes from notification")
    }
    
    private func triggerBuddyNotification(reminderId: UUID, userInfo: [AnyHashable: Any]) async {
        // Post notification for BuddyMessageManager to handle
        await MainActor.run {
            NotificationCenter.default.post(
                name: .buddyAlertTriggered,
                object: nil,
                userInfo: ["reminderId": reminderId]
            )
        }
        
        print("🐎 Cavalry triggered for reminder \(reminderId)!")
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let reminderCompleted = Notification.Name("reminderCompleted")
    static let reminderSnoozed = Notification.Name("reminderSnoozed")
    static let buddyAlertTriggered = Notification.Name("buddyAlertTriggered")
}
