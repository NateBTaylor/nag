//
//  OnboardingPermissionsView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// Permission request screen - frames notifications as trust between user and Knight
struct OnboardingPermissionsView: View {
    let onContinue: () -> Void
    
    @Environment(NotificationManager.self) private var notificationManager
    @Environment(UserSettings.self) private var settings
    
    @State private var permissionState: PermissionState = .notRequested
    @State private var isAnimating = false
    
    enum PermissionState {
        case notRequested
        case requesting
        case granted
        case denied
    }
    
    var body: some View {
        ZStack {
            // Background
            Color(red: 0.08, green: 0.08, blue: 0.15)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Knight with shield
                ZStack {
                    KnightAvatarView(
                        preset: .large,
                        mood: permissionMood,
                        customization: .default
                    )
                    
                    // Bell indicator
                    if permissionState == .granted {
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.green)
                            .offset(x: 50, y: -50)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                
                // Content based on state
                VStack(spacing: 20) {
                    Text(titleText)
                        .font(.system(size: 28, weight: .bold, design: .serif))
                        .foregroundColor(.yellow)
                        .multilineTextAlignment(.center)
                    
                    Text(subtitleText)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.horizontal, 30)
                }
                
                Spacer()
                
                // Permission features list
                if permissionState == .notRequested {
                    permissionFeaturesList
                }
                
                Spacer()
                
                // Action button
                actionButton
                
                // Skip option (only if not yet requested)
                if permissionState == .notRequested {
                    Button {
                        onContinue()
                    } label: {
                        Text("Skip for now")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
                
                Spacer()
            }
            .padding(.vertical, 40)
        }
    }
    
    // MARK: - Dynamic Content
    
    private var permissionMood: MascotManager.KnightMood {
        switch permissionState {
        case .notRequested, .requesting: return .vigilant
        case .granted: return .proud
        case .denied: return .disappointed
        }
    }
    
    private var titleText: String {
        switch permissionState {
        case .notRequested:
            return "To Guard You,\nI Need Your Trust"
        case .requesting:
            return "Awaiting Your Decision..."
        case .granted:
            return "Trust Established!"
        case .denied:
            return "I Understand"
        }
    }
    
    private var subtitleText: String {
        let knightName = settings.knightName
        
        switch permissionState {
        case .notRequested:
            return "\(knightName) needs permission to send you reminders. Without this, I cannot call out when duty awaits."
        case .requesting:
            return "Please respond to the system prompt."
        case .granted:
            return "\(knightName) is now fully equipped to guard your important tasks. No reminder shall escape my watch!"
        case .denied:
            return "I can still track your tasks, but I won't be able to notify you when they're due. You can enable this later in Settings."
        }
    }
    
    // MARK: - Features List
    
    private var permissionFeaturesList: some View {
        VStack(spacing: 16) {
            permissionFeature(
                icon: "bell.badge.fill",
                title: "Reminders",
                description: "Get notified when tasks are due"
            )
            
            permissionFeature(
                icon: "arrow.up.forward.circle.fill",
                title: "Escalation",
                description: "Increasing urgency for critical tasks"
            )
            
            permissionFeature(
                icon: "moon.fill",
                title: "Quiet Hours",
                description: "Respect your rest with smart scheduling"
            )
        }
        .padding(.horizontal, 30)
    }
    
    private func permissionFeature(icon: String, title: String, description: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.yellow)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
            
            Spacer()
        }
        .padding()
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    // MARK: - Action Button
    
    @ViewBuilder
    private var actionButton: some View {
        switch permissionState {
        case .notRequested:
            Button {
                requestPermission()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "bell.fill")
                    Text("Grant Permission")
                }
                .font(.headline)
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.yellow)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 40)
            
        case .requesting:
            ProgressView()
                .tint(.yellow)
                .scaleEffect(1.5)
                .padding()
            
        case .granted:
            Button {
                HapticManager.shared.success()
                onContinue()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                    Text("Continue")
                }
                .font(.headline)
                .foregroundColor(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.green)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 40)
            
        case .denied:
            Button {
                onContinue()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.right")
                    Text("Continue Anyway")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.gray)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Actions
    
    private func requestPermission() {
        HapticManager.shared.mediumTap()
        
        withAnimation {
            permissionState = .requesting
        }
        
        Task {
            let granted = await notificationManager.requestAuthorization()
            
            await MainActor.run {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                    permissionState = granted ? .granted : .denied
                }
                
                if granted {
                    HapticManager.shared.success()
                } else {
                    HapticManager.shared.warning()
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    OnboardingPermissionsView(onContinue: {})
        .environment(NotificationManager.shared)
        .environment(UserSettings.shared)
}
