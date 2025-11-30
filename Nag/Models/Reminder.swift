import Foundation
import SwiftData

@Model
class Reminder: Identifiable {
    @Attribute(.unique) var id: UUID
    var title: String
    var note: String?
    var date: Date
    var nagLevel: Int
    var nagInterval: Int
    var escalate: Bool
    var buddyID: String?
    var customBuddyMessage: String?
    var isCompleted: Bool
    var createdAt: Date
    
    // Cavalry tracking
    var cavalryTriggered: Bool
    var cavalryTriggeredAt: Date?
    var cavalryCancelled: Bool

    init(
        title: String,
        note: String? = nil,
        date: Date,
        nagLevel: Int = 1,
        nagInterval: Int = 60,
        escalate: Bool = false,
        buddyID: String? = nil,
        customBuddyMessage: String? = nil,
        isCompleted: Bool = false
    ) {
        self.id = UUID()
        self.title = title
        self.note = note
        self.date = date
        self.nagLevel = nagLevel
        self.nagInterval = nagInterval
        self.escalate = escalate
        self.buddyID = buddyID
        self.customBuddyMessage = customBuddyMessage
        self.isCompleted = isCompleted
        self.createdAt = .now
        self.cavalryTriggered = false
        self.cavalryTriggeredAt = nil
        self.cavalryCancelled = false
    }

    // MARK: - Computed helpers (not stored)
    var isOverdue: Bool {
        return date <= Date() && !isCompleted
    }

    var nextNagText: String {
        let interval = date.timeIntervalSinceNow
        if interval <= 0 { return "Overdue" }
        if interval < 60 { return "In \(Int(interval)) sec" }
        if interval < 3600 { return "In \(Int(interval / 60)) min" }
        return date.formatted(date: .omitted, time: .shortened)
    }
    
    /// Get the assigned buddy for this reminder
    var assignedBuddy: AccountabilityBuddy? {
        guard let buddyID = buddyID,
              let uuid = UUID(uuidString: buddyID) else {
            return BuddyMessageManager.shared.defaultBuddy
        }
        return BuddyMessageManager.shared.buddies.first { $0.id == uuid }
    }
    
    /// Check if this reminder has cavalry (buddy) enabled
    var hasCavalryEnabled: Bool {
        return nagLevel >= 4 && (buddyID != nil || BuddyMessageManager.shared.defaultBuddy != nil)
    }
}

