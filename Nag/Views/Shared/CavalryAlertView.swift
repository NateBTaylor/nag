//
//  CavalryAlertView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// Full-screen alert shown when cavalry (buddy text) is about to be sent
/// Gives user a grace period to complete the task before the text goes out
struct CavalryAlertView: View {
    let reminder: Reminder
    let buddy: AccountabilityBuddy
    let onComplete: () -> Void
    let onCancel: () -> Void
    
    @Environment(BuddyMessageManager.self) private var buddyManager
    @State private var pulseAnimation = false
    @State private var sendingState: SendingState = .countdown
    
    enum SendingState {
        case countdown
        case sending
        case sent(buddyName: String)
        case failed(error: String)
    }
    
    var body: some View {
        ZStack {
            // Pulsing red background
            Color.red
                .opacity(pulseAnimation ? 0.3 : 0.2)
                .ignoresSafeArea()
                .animation(
                    .easeInOut(duration: 0.5).repeatForever(autoreverses: true),
                    value: pulseAnimation
                )
            
            VStack(spacing: 24) {
                Spacer()
                
                // Knight in distress
                KnightAvatarView(
                    preset: .large,
                    mood: sendingState.knightMood,
                    customization: UserSettings.shared.knightCustomization
                )
                
                // Alert text
                VStack(spacing: 12) {
                    Text(sendingState.title)
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text(sendingState.subtitle(buddyName: buddy.name))
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.9))
                }
                
                // State-specific content
                switch sendingState {
                case .countdown:
                    countdownView
                    
                case .sending:
                    sendingView
                    
                case .sent(let buddyName):
                    sentView(buddyName: buddyName)
                    
                case .failed(let error):
                    failedView(error: error)
                }
                
                // Task info
                VStack(spacing: 8) {
                    Text("Task:")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                    
                    Text(reminder.title)
                        .font(.headline)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                }
                .padding()
                .background(Color.white.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 20)
                
                Spacer()
                
                // Action buttons
                actionButtons
            }
        }
        .onAppear {
            pulseAnimation = true
        }
        .onChange(of: buddyManager.cavalryCountdownSeconds) { _, newValue in
            if newValue <= 0 && sendingState.isCountdown {
                sendSMS()
            }
        }
    }
    
    // MARK: - Countdown View
    
    private var countdownView: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.3), lineWidth: 8)
                .frame(width: 140, height: 140)
            
            Circle()
                .trim(from: 0, to: CGFloat(buddyManager.cavalryCountdownSeconds) / CGFloat(buddyManager.cavalryGracePeriod))
                .stroke(Color.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: 140, height: 140)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: buddyManager.cavalryCountdownSeconds)
            
            VStack(spacing: 4) {
                Text("\(buddyManager.cavalryCountdownSeconds)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .contentTransition(.numericText())
                
                Text("seconds")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
    
    // MARK: - Sending View
    
    private var sendingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(2)
                .tint(.white)
            
            Text("Sending text to \(buddy.name)...")
                .font(.headline)
                .foregroundColor(.white)
        }
        .padding(.vertical, 40)
    }
    
    // MARK: - Sent View
    
    private func sentView(buddyName: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
            
            Text("Text sent to \(buddyName)!")
                .font(.headline)
                .foregroundColor(.white)
            
            Text("They've been notified to check in on you.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - Failed View
    
    private func failedView(error: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            
            Text("Failed to send")
                .font(.headline)
                .foregroundColor(.white)
            
            Text(error)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            
            Button {
                sendSMS()
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Retry")
                }
                .font(.headline)
                .foregroundColor(.orange)
                .padding(.horizontal, 30)
                .padding(.vertical, 12)
                .background(Color.white)
                .clipShape(Capsule())
            }
        }
        .padding(.vertical, 20)
    }
    
    // MARK: - Action Buttons
    
    private var actionButtons: some View {
        VStack(spacing: 16) {
            // Complete task button (primary) - always visible
            Button {
                HapticManager.shared.celebration()
                onComplete()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title2)
                    Text(sendingState.isSent ? "Done" : "I Did It! Cancel Cavalry")
                        .fontWeight(.bold)
                }
                .foregroundColor(.green)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            
            // Secondary button based on state
            if !sendingState.isSent {
                Button {
                    onCancel()
                } label: {
                    Text(sendingState.isCountdown ? "Let it Send" : "Dismiss")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                }
            }
        }
        .padding(.horizontal, 30)
        .padding(.bottom, 50)
    }
    
    // MARK: - Actions
    
    private func sendSMS() {
        sendingState = .sending
        HapticManager.shared.heavyTap()
        
        Task {
            let result = await buddyManager.sendCavalrySMSAutomatically(for: reminder)
            
            await MainActor.run {
                switch result {
                case .sent(_, let buddyName):
                    HapticManager.shared.success()
                    sendingState = .sent(buddyName: buddyName)
                    
                    // Auto-dismiss after 3 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        onCancel()
                    }
                    
                case .noBuddyConfigured:
                    sendingState = .failed(error: "No accountability buddy configured")
                    
                case .rateLimited(let wait):
                    let minutes = Int(wait / 60)
                    sendingState = .failed(error: "Rate limited. Try again in \(minutes) minutes.")
                    
                case .quietHours(let buddy):
                    sendingState = .failed(error: "\(buddy.name) is in quiet hours")
                    
                case .failed(let error):
                    HapticManager.shared.error()
                    sendingState = .failed(error: error)
                    
                case .cancelled:
                    onCancel()
                }
            }
        }
    }
}

// MARK: - SendingState Helpers

extension CavalryAlertView.SendingState {
    var isCountdown: Bool {
        if case .countdown = self { return true }
        return false
    }
    
    var isSent: Bool {
        if case .sent = self { return true }
        return false
    }
    
    var knightMood: MascotManager.KnightMood {
        switch self {
        case .countdown: return .distressed
        case .sending: return .alert
        case .sent: return .relieved
        case .failed: return .concerned
        }
    }
    
    var title: String {
        switch self {
        case .countdown: return "🎺 CAVALRY INCOMING!"
        case .sending: return "📤 SENDING..."
        case .sent: return "✅ CAVALRY DEPLOYED!"
        case .failed: return "⚠️ SEND FAILED"
        }
    }
    
    func subtitle(buddyName: String) -> String {
        switch self {
        case .countdown: return "Texting \(buddyName) in..."
        case .sending: return "Contacting \(buddyName)..."
        case .sent: return "\(buddyName) has been notified"
        case .failed: return "Could not reach \(buddyName)"
        }
    }
}

// MARK: - View Modifier

extension View {
    func cavalryAlert(
        buddyManager: BuddyMessageManager,
        reminder: Reminder?,
        onComplete: @escaping () -> Void
    ) -> some View {
        self.fullScreenCover(isPresented: Binding(
            get: { buddyManager.showCavalryAlert && reminder != nil },
            set: { if !$0 { buddyManager.cancelCavalryCountdown() } }
        )) {
            if let reminder = reminder,
               let buddy = buddyManager.getBuddy(byId: reminder.buddyID) {
                CavalryAlertView(
                    reminder: reminder,
                    buddy: buddy,
                    onComplete: {
                        buddyManager.cancelCavalryCountdown()
                        onComplete()
                    },
                    onCancel: {
                        buddyManager.showCavalryAlert = false
                    }
                )
                .environment(buddyManager)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    CavalryAlertView(
        reminder: Reminder(
            title: "Take evening medication",
            date: Date().addingTimeInterval(-300),
            nagLevel: 4
        ),
        buddy: AccountabilityBuddy(
            name: "Mom",
            phoneNumber: "+1234567890",
            relationship: .family
        ),
        onComplete: {},
        onCancel: {}
    )
    .environment(BuddyMessageManager.shared)
}
