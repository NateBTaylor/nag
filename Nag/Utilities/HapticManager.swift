//
//  HapticManager.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import UIKit
import SwiftUI

/// Manages haptic feedback throughout the app
final class HapticManager {
    
    // MARK: - Singleton
    static let shared = HapticManager()
    
    // MARK: - Generators
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let notificationFeedback = UINotificationFeedbackGenerator()
    
    private init() {
        // Prepare generators for faster response
        prepareAll()
    }
    
    private func prepareAll() {
        lightImpact.prepare()
        mediumImpact.prepare()
        heavyImpact.prepare()
        selectionFeedback.prepare()
        notificationFeedback.prepare()
    }
    
    // MARK: - Settings Check
    
    private var isEnabled: Bool {
        UserSettings.shared.hapticsEnabled
    }
    
    // MARK: - Basic Feedback
    
    func lightTap() {
        guard isEnabled else { return }
        lightImpact.impactOccurred()
    }
    
    func mediumTap() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred()
    }
    
    func heavyTap() {
        guard isEnabled else { return }
        heavyImpact.impactOccurred()
    }
    
    func selection() {
        guard isEnabled else { return }
        selectionFeedback.selectionChanged()
    }
    
    func success() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.success)
    }
    
    func warning() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.warning)
    }
    
    func error() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.error)
    }
    
    // MARK: - App-Specific Feedback
    
    /// Feedback when completing a reminder - celebratory!
    func celebration() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.success)
        
        // Double tap for extra satisfaction
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.mediumImpact.impactOccurred()
        }
    }
    
    /// Feedback when deleting something
    func delete() {
        guard isEnabled else { return }
        rigidImpact.impactOccurred()
    }
    
    /// Feedback when snoozing
    func snooze() {
        guard isEnabled else { return }
        softImpact.impactOccurred()
    }
    
    /// Feedback for nag level slider changes
    func nagLevelChange() {
        guard isEnabled else { return }
        selectionFeedback.selectionChanged()
    }
    
    /// Feedback when tapping oath lines during onboarding
    func oathTap() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred()
    }
    
    /// Feedback when Knight mood/state changes
    func knightStateChange() {
        guard isEnabled else { return }
        softImpact.impactOccurred()
    }
    
    /// Feedback for button pop (FAB, etc.)
    func buttonPop() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred(intensity: 0.8)
    }
    
    /// Feedback for escalation warnings
    func escalationWarning(level: Int) {
        guard isEnabled else { return }
        
        switch level {
        case 0...1:
            lightImpact.impactOccurred()
        case 2:
            mediumImpact.impactOccurred()
        case 3:
            heavyImpact.impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.heavyImpact.impactOccurred()
            }
        case 4:
            // Nuclear - triple tap
            heavyImpact.impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.heavyImpact.impactOccurred()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
                self?.rigidImpact.impactOccurred()
            }
        default:
            mediumImpact.impactOccurred()
        }
    }
    
    /// Feedback for achievement unlock
    func achievementUnlock() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.success)
        
        // Celebratory pattern
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.mediumImpact.impactOccurred()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.heavyImpact.impactOccurred()
        }
    }
    
    /// Feedback for streak milestones
    func streakMilestone(count: Int) {
        guard isEnabled else { return }
        
        // More celebration for bigger milestones
        let taps = min(count / 7, 5) // 1 tap per week, max 5
        
        notificationFeedback.notificationOccurred(.success)
        
        for i in 1...max(1, taps) {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.12) { [weak self] in
                self?.mediumImpact.impactOccurred()
            }
        }
    }
}
