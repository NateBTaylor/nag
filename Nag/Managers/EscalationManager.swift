//
//  EscalationManager.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation
import SwiftUI

/// Manages the escalation state machine, tracking reminder urgency over time
@Observable
final class EscalationManager {
    
    // MARK: - Singleton
    static let shared = EscalationManager()
    
    // MARK: - State
    private var escalationStates: [UUID: EscalationState] = [:]
    private var snoozeCounters: [UUID: Int] = [:]
    
    /// Maximum snoozes before we warn the user
    private let maxSnoozesBeforeWarning = 3
    
    /// Maximum snoozes before buddy gets extra-concerned message
    private let maxSnoozesBeforeCritical = 5
    
    private init() {}
    
    // MARK: - Escalation State
    
    struct EscalationState: Codable {
        let reminderId: UUID
        var currentStep: Int
        var totalSteps: Int
        var lastNotificationDate: Date?
        var status: Status
        var nagLevel: Int
        
        enum Status: String, Codable {
            case scheduled    // Initial state
            case active       // First notification sent
            case escalating   // Multiple notifications sent
            case critical     // High escalation
            case cavalry      // Buddy notification pending/sent
            case completed    // User responded
            case expired      // Abandoned without response
        }
    }
    
    // MARK: - State Management
    
    /// Register a new reminder for escalation tracking
    func registerReminder(_ reminder: Reminder) {
        let totalSteps = stepsForNagLevel(reminder.nagLevel)
        
        let state = EscalationState(
            reminderId: reminder.id,
            currentStep: 0,
            totalSteps: totalSteps,
            lastNotificationDate: nil,
            status: .scheduled,
            nagLevel: reminder.nagLevel
        )
        
        escalationStates[reminder.id] = state
        snoozeCounters[reminder.id] = 0
    }
    
    /// Update escalation state when a notification is delivered
    func notificationDelivered(for reminderId: UUID, step: Int) {
        guard var state = escalationStates[reminderId] else { return }
        
        state.currentStep = step
        state.lastNotificationDate = Date()
        
        // Update status based on progress
        if step == 0 {
            state.status = .active
        } else if step >= state.totalSteps - 1 && state.nagLevel >= 4 {
            state.status = .cavalry
        } else if step >= state.totalSteps / 2 {
            state.status = .critical
        } else {
            state.status = .escalating
        }
        
        escalationStates[reminderId] = state
        
        // Notify MascotManager to update mood if this is concerning
        if state.status == .critical || state.status == .cavalry {
            HapticManager.shared.escalationWarning(level: state.nagLevel)
        }
    }
    
    /// Mark reminder as completed
    func markCompleted(for reminderId: UUID) {
        guard var state = escalationStates[reminderId] else { return }
        state.status = .completed
        escalationStates[reminderId] = state
        snoozeCounters[reminderId] = nil
    }
    
    /// Record a snooze and check for abuse
    func recordSnooze(for reminderId: UUID) -> SnoozeResult {
        let currentCount = (snoozeCounters[reminderId] ?? 0) + 1
        snoozeCounters[reminderId] = currentCount
        
        if currentCount >= maxSnoozesBeforeCritical {
            MascotManager.shared.expressDisappointment(reason: .tooManySnoozes)
            return .critical(count: currentCount)
        } else if currentCount >= maxSnoozesBeforeWarning {
            return .warning(count: currentCount)
        }
        
        return .allowed(count: currentCount)
    }
    
    enum SnoozeResult {
        case allowed(count: Int)
        case warning(count: Int)
        case critical(count: Int)
    }
    
    /// Get current state for a reminder
    func getState(for reminderId: UUID) -> EscalationState? {
        return escalationStates[reminderId]
    }
    
    /// Get snooze count for a reminder
    func getSnoozeCount(for reminderId: UUID) -> Int {
        return snoozeCounters[reminderId] ?? 0
    }
    
    /// Clean up state for deleted reminder
    func removeState(for reminderId: UUID) {
        escalationStates.removeValue(forKey: reminderId)
        snoozeCounters.removeValue(forKey: reminderId)
    }
    
    // MARK: - Analytics
    
    /// Get escalation effectiveness stats
    func getStats() -> EscalationStats {
        let states = Array(escalationStates.values)
        
        let completed = states.filter { $0.status == .completed }
        let avgStepsToComplete = completed.isEmpty ? 0 :
            Double(completed.map { $0.currentStep }.reduce(0, +)) / Double(completed.count)
        
        let cavalryTriggered = states.filter { $0.status == .cavalry }.count
        let expired = states.filter { $0.status == .expired }.count
        
        return EscalationStats(
            totalTracked: states.count,
            completedCount: completed.count,
            averageStepsToComplete: avgStepsToComplete,
            cavalryTriggeredCount: cavalryTriggered,
            expiredCount: expired
        )
    }
    
    struct EscalationStats {
        let totalTracked: Int
        let completedCount: Int
        let averageStepsToComplete: Double
        let cavalryTriggeredCount: Int
        let expiredCount: Int
        
        var completionRate: Double {
            guard totalTracked > 0 else { return 0 }
            return Double(completedCount) / Double(totalTracked)
        }
    }
    
    // MARK: - Helpers
    
    private func stepsForNagLevel(_ level: Int) -> Int {
        switch level {
        case 0: return 1
        case 1: return 5
        case 2: return 6
        case 3: return 7
        case 4: return 5 // Then buddy
        default: return 1
        }
    }
    
    /// Calculate urgency score for sorting/display
    func urgencyScore(for reminder: Reminder) -> Int {
        let state = escalationStates[reminder.id]
        var score = 0
        
        // Base score from nag level
        score += reminder.nagLevel * 20
        
        // Add score if overdue
        if reminder.isOverdue {
            score += 50
            
            // More overdue = more urgent
            let overdueMinutes = -reminder.date.timeIntervalSinceNow / 60
            score += min(Int(overdueMinutes / 5), 50) // +1 per 5 min, max +50
        }
        
        // Add score based on escalation state
        if let state = state {
            score += state.currentStep * 10
            
            switch state.status {
            case .cavalry: score += 100
            case .critical: score += 75
            case .escalating: score += 25
            default: break
            }
        }
        
        // Snooze penalty
        let snoozeCount = snoozeCounters[reminder.id] ?? 0
        score += snoozeCount * 15
        
        return score
    }
}

// MARK: - Urgency Display Helpers

extension EscalationManager {
    
    /// Get a display-friendly urgency level
    func urgencyLevel(for reminder: Reminder) -> UrgencyLevel {
        let score = urgencyScore(for: reminder)
        
        switch score {
        case 0..<30: return .low
        case 30..<60: return .medium
        case 60..<100: return .high
        case 100..<150: return .critical
        default: return .extreme
        }
    }
    
    enum UrgencyLevel: String {
        case low, medium, high, critical, extreme
        
        var color: Color {
            switch self {
            case .low: return .blue
            case .medium: return .green
            case .high: return .yellow
            case .critical: return .orange
            case .extreme: return .red
            }
        }
        
        var icon: String {
            switch self {
            case .low: return "bell"
            case .medium: return "bell.fill"
            case .high: return "bell.badge"
            case .critical: return "bell.badge.fill"
            case .extreme: return "exclamationmark.triangle.fill"
            }
        }
    }
}
