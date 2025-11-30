//
//  BuddyMessageManager.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation
import SwiftUI
import Contacts

/// Manages the Accountability Buddy system for Tier 4 (Cavalry) reminders
@Observable
final class BuddyMessageManager: NSObject {
    
    // MARK: - Singleton
    static let shared = BuddyMessageManager()
    
    // MARK: - State
    var buddies: [AccountabilityBuddy] = []
    var defaultBuddyId: UUID?
    
    // Active cavalry state
    var activeCavalryReminderId: UUID?
    var cavalryCountdownSeconds: Int = 0
    var showCavalryAlert: Bool = false
    
    // SMS sending state
    var isSendingSMS: Bool = false
    var lastSMSError: String?
    var lastSMSSentAt: Date?
    
    // Rate limiting
    private var alertsSentToday: [UUID: Int] = [:]
    private var lastAlertDates: [UUID: Date] = [:]
    
    /// Grace period before buddy is actually texted (seconds)
    let cavalryGracePeriod: Int = 60
    
    /// Maximum buddy alerts per day per buddy
    private let maxAlertsPerDay = 3
    
    /// Minimum time between alerts to same buddy (minutes)
    private let minMinutesBetweenAlerts = 30
    
    // Timers
    private var cavalryTimer: Timer?
    
    // MARK: - Storage Keys
    private enum Keys {
        static let buddies = "accountabilityBuddies"
        static let defaultBuddyId = "defaultBuddyId"
        static let alertHistory = "buddyAlertHistory"
    }
    
    private override init() {
        super.init()
        loadBuddies()
        setupNotificationObservers()
    }
    
    // MARK: - Setup
    
    private func setupNotificationObservers() {
        // Handle cavalry trigger from notification system
        NotificationCenter.default.addObserver(
            forName: .buddyAlertTriggered,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let reminderId = notification.userInfo?["reminderId"] as? UUID {
                self?.startCavalryCountdown(for: reminderId)
            }
        }
        
        // Handle reminder completion (cancel cavalry if active)
        NotificationCenter.default.addObserver(
            forName: .reminderCompleted,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            if let reminderId = notification.userInfo?["reminderId"] as? UUID {
                self?.cancelCavalryIfActive(for: reminderId)
            }
        }
    }
    
    // MARK: - Buddy Management
    
    func addBuddy(_ buddy: AccountabilityBuddy) {
        buddies.append(buddy)
        saveBuddies()
        
        // Set as default if first buddy
        if buddies.count == 1 {
            setDefaultBuddy(buddy)
        }
        
        // Check for achievement
        if buddies.count >= 3 {
            UserSettings.shared.unlockAchievement(.socialButterfly)
            MascotManager.shared.celebrateAchievement(.socialButterfly)
        }
    }
    
    func removeBuddy(_ buddy: AccountabilityBuddy) {
        buddies.removeAll { $0.id == buddy.id }
        if defaultBuddyId == buddy.id {
            defaultBuddyId = buddies.first?.id
        }
        saveBuddies()
    }
    
    func updateBuddy(_ buddy: AccountabilityBuddy) {
        if let index = buddies.firstIndex(where: { $0.id == buddy.id }) {
            buddies[index] = buddy
            saveBuddies()
        }
    }
    
    func setDefaultBuddy(_ buddy: AccountabilityBuddy?) {
        defaultBuddyId = buddy?.id
        UserDefaults.standard.set(buddy?.id.uuidString, forKey: Keys.defaultBuddyId)
    }
    
    var defaultBuddy: AccountabilityBuddy? {
        guard let id = defaultBuddyId else { return buddies.first }
        return buddies.first { $0.id == id }
    }
    
    func getBuddy(byId id: String?) -> AccountabilityBuddy? {
        guard let idString = id, let uuid = UUID(uuidString: idString) else {
            return defaultBuddy
        }
        return buddies.first { $0.id == uuid } ?? defaultBuddy
    }
    
    // MARK: - Persistence
    
    private func loadBuddies() {
        if let data = UserDefaults.standard.data(forKey: Keys.buddies),
           let decoded = try? JSONDecoder().decode([AccountabilityBuddy].self, from: data) {
            buddies = decoded
        }
        
        if let idString = UserDefaults.standard.string(forKey: Keys.defaultBuddyId),
           let uuid = UUID(uuidString: idString) {
            defaultBuddyId = uuid
        }
        
        loadAlertHistory()
    }
    
    private func saveBuddies() {
        if let data = try? JSONEncoder().encode(buddies) {
            UserDefaults.standard.set(data, forKey: Keys.buddies)
        }
    }
    
    private func loadAlertHistory() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let data = UserDefaults.standard.data(forKey: Keys.alertHistory),
           let history = try? JSONDecoder().decode(AlertHistory.self, from: data) {
            
            if calendar.isDate(history.date, inSameDayAs: today) {
                alertsSentToday = history.counts
                lastAlertDates = history.lastAlerts
            } else {
                // New day, reset counters
                alertsSentToday = [:]
                lastAlertDates = [:]
            }
        }
    }
    
    private func saveAlertHistory() {
        let history = AlertHistory(
            date: Date(),
            counts: alertsSentToday,
            lastAlerts: lastAlertDates
        )
        if let data = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(data, forKey: Keys.alertHistory)
        }
    }
    
    private struct AlertHistory: Codable {
        let date: Date
        let counts: [UUID: Int]
        let lastAlerts: [UUID: Date]
    }
    
    // MARK: - Cavalry Flow
    
    /// Start the cavalry countdown - gives user grace period to complete task
    func startCavalryCountdown(for reminderId: UUID) {
        // Cancel any existing countdown
        cancelCavalryCountdown()
        
        activeCavalryReminderId = reminderId
        cavalryCountdownSeconds = cavalryGracePeriod
        showCavalryAlert = true
        
        HapticManager.shared.escalationWarning(level: 4)
        
        // Start countdown timer
        cavalryTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self = self else {
                timer.invalidate()
                return
            }
            
            self.cavalryCountdownSeconds -= 1
            
            // Haptic tick every 10 seconds
            if self.cavalryCountdownSeconds % 10 == 0 && self.cavalryCountdownSeconds > 0 {
                HapticManager.shared.warning()
            }
            
            // Final countdown haptics
            if self.cavalryCountdownSeconds <= 5 && self.cavalryCountdownSeconds > 0 {
                HapticManager.shared.heavyTap()
            }
            
            if self.cavalryCountdownSeconds <= 0 {
                timer.invalidate()
                self.executeCavalry(for: reminderId)
            }
        }
    }
    
    /// Cancel the cavalry countdown (user completed task in time)
    func cancelCavalryCountdown() {
        cavalryTimer?.invalidate()
        cavalryTimer = nil
        activeCavalryReminderId = nil
        cavalryCountdownSeconds = 0
        showCavalryAlert = false
    }
    
    /// Cancel cavalry if it's active for a specific reminder
    func cancelCavalryIfActive(for reminderId: UUID) {
        if activeCavalryReminderId == reminderId {
            cancelCavalryCountdown()
            
            // Post notification that cavalry was cancelled
            NotificationCenter.default.post(
                name: .cavalryCancelled,
                object: nil,
                userInfo: ["reminderId": reminderId]
            )
        }
    }
    
    /// Execute the cavalry - send the SMS automatically via backend
    private func executeCavalry(for reminderId: UUID) {
        showCavalryAlert = false
        
        // Post notification to trigger SMS sending
        NotificationCenter.default.post(
            name: .executeCavalrySMS,
            object: nil,
            userInfo: ["reminderId": reminderId]
        )
    }
    
    // MARK: - SMS Sending (via Backend)
    
    /// Send cavalry SMS automatically via backend API
    /// - Parameter reminder: The reminder that triggered cavalry
    /// - Returns: Result indicating success or failure
    func sendCavalrySMSAutomatically(for reminder: Reminder) async -> CavalryResult {
        guard let buddy = getBuddy(byId: reminder.buddyID) else {
            return .noBuddyConfigured
        }
        
        guard canSendAlert(to: buddy) else {
            return .rateLimited(remainingWait: timeUntilCanSend(to: buddy))
        }
        
        guard buddy.isAvailable(at: Date()) else {
            return .quietHours(buddy: buddy)
        }
        
        // Send via backend service
        isSendingSMS = true
        lastSMSError = nil
        
        do {
            let messageId = try await CavalrySMSService.shared.sendCavalryAlert(
                for: reminder,
                to: buddy,
                userName: UserSettings.shared.userName
            )
            
            // Success!
            isSendingSMS = false
            lastSMSSentAt = Date()
            
            // Record the alert
            recordAlert(to: buddy)
            
            // Unlock achievement on first use
            if !UserSettings.shared.isAchievementUnlocked(.cavalry) {
                UserSettings.shared.unlockAchievement(.cavalry)
                await MainActor.run {
                    MascotManager.shared.celebrateAchievement(.cavalry)
                }
            }
            
            return .sent(messageId: messageId, buddyName: buddy.name)
            
        } catch let error as CavalrySMSService.SMSError {
            isSendingSMS = false
            lastSMSError = error.localizedDescription
            return .failed(error: error.localizedDescription)
            
        } catch {
            isSendingSMS = false
            lastSMSError = error.localizedDescription
            return .failed(error: error.localizedDescription)
        }
    }
    
    enum CavalryResult {
        case sent(messageId: String, buddyName: String)
        case noBuddyConfigured
        case rateLimited(remainingWait: TimeInterval)
        case quietHours(buddy: AccountabilityBuddy)
        case failed(error: String)
        case cancelled
    }
    
    // MARK: - Rate Limiting
    
    private func canSendAlert(to buddy: AccountabilityBuddy) -> Bool {
        // Check daily limit
        let todayCount = alertsSentToday[buddy.id] ?? 0
        if todayCount >= maxAlertsPerDay {
            return false
        }
        
        // Check minimum time between alerts
        if let lastAlert = lastAlertDates[buddy.id] {
            let minutesSinceLastAlert = Date().timeIntervalSince(lastAlert) / 60
            if minutesSinceLastAlert < Double(minMinutesBetweenAlerts) {
                return false
            }
        }
        
        return true
    }
    
    private func timeUntilCanSend(to buddy: AccountabilityBuddy) -> TimeInterval {
        guard let lastAlert = lastAlertDates[buddy.id] else {
            return 0
        }
        let nextAllowed = lastAlert.addingTimeInterval(TimeInterval(minMinutesBetweenAlerts * 60))
        return max(0, nextAllowed.timeIntervalSinceNow)
    }
    
    private func recordAlert(to buddy: AccountabilityBuddy) {
        alertsSentToday[buddy.id] = (alertsSentToday[buddy.id] ?? 0) + 1
        lastAlertDates[buddy.id] = Date()
        saveAlertHistory()
    }
    
    /// Get remaining alerts available for a buddy today
    func remainingAlerts(for buddy: AccountabilityBuddy) -> Int {
        let sent = alertsSentToday[buddy.id] ?? 0
        return max(0, maxAlertsPerDay - sent)
    }
    
    // MARK: - Test Message
    
    func sendTestMessage(to buddy: AccountabilityBuddy) async -> CavalryResult {
        let userName = UserSettings.shared.userName.isEmpty ? "Your friend" : UserSettings.shared.userName
        let message = """
        Hey \(buddy.name)! This is a test from Nag. \
        \(userName) has added you as an accountability buddy. \
        If they ignore an important reminder, you might get a text asking you to check in on them.
        """
        
        do {
            let messageId = try await CavalrySMSService.shared.sendSMS(
                to: buddy.phoneNumber,
                message: message
            )
            return .sent(messageId: messageId, buddyName: buddy.name)
        } catch let error as CavalrySMSService.SMSError {
            return .failed(error: error.localizedDescription)
        } catch {
            return .failed(error: error.localizedDescription)
        }
    }
}

// MARK: - Accountability Buddy Model

struct AccountabilityBuddy: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String
    var phoneNumber: String
    var relationship: Relationship
    var defaultMessage: String
    var quietHoursEnabled: Bool
    var quietHoursStart: Int  // Hour 0-23
    var quietHoursEnd: Int    // Hour 0-23
    var isOptedIn: Bool
    var optInDate: Date?
    
    enum Relationship: String, Codable, CaseIterable {
        case partner = "Partner"
        case family = "Family"
        case friend = "Friend"
        case coworker = "Coworker"
        case roommate = "Roommate"
        case other = "Other"
        
        var icon: String {
            switch self {
            case .partner: return "heart.fill"
            case .family: return "house.fill"
            case .friend: return "person.2.fill"
            case .coworker: return "briefcase.fill"
            case .roommate: return "building.2.fill"
            case .other: return "person.fill"
            }
        }
    }
    
    init(
        name: String,
        phoneNumber: String,
        relationship: Relationship = .friend,
        defaultMessage: String? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.phoneNumber = phoneNumber
        self.relationship = relationship
        self.defaultMessage = defaultMessage ?? AccountabilityBuddy.defaultMessageTemplate
        self.quietHoursEnabled = true
        self.quietHoursStart = 22
        self.quietHoursEnd = 8
        self.isOptedIn = false
        self.optInDate = nil
    }
    
    static let defaultMessageTemplate = """
    Hey! This is Nag (the app). {USER} asked me to remind them about "{TASK}" and they haven't responded after multiple attempts. Can you check in on them? Thanks!
    """
    
    /// Check if buddy is available at given time (respects quiet hours)
    func isAvailable(at date: Date) -> Bool {
        guard quietHoursEnabled else { return true }
        
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        
        if quietHoursStart < quietHoursEnd {
            // Simple case: quiet from 22-08 means NOT available during those hours
            return hour < quietHoursStart || hour >= quietHoursEnd
        } else {
            // Wrap case: quiet from 22-08 wraps around midnight
            return hour >= quietHoursEnd && hour < quietHoursStart
        }
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let showBuddyMessageComposer = Notification.Name("showBuddyMessageComposer")
    static let executeCavalrySMS = Notification.Name("executeCavalrySMS")
    static let cavalryCancelled = Notification.Name("cavalryCancelled")
    static let cavalrySMSSent = Notification.Name("cavalrySMSSent")
    static let cavalrySMSFailed = Notification.Name("cavalrySMSFailed")
}
