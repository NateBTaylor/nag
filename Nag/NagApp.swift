//
//  NagApp.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI
import SwiftData
import Combine

@main
struct NagApp: App {
    
    // MARK: - Managers (initialized once)
    @State private var notificationManager = NotificationManager.shared
    @State private var mascotManager = MascotManager.shared
    @State private var escalationManager = EscalationManager.shared
    @State private var buddyManager = BuddyMessageManager.shared
    @State private var userSettings = UserSettings.shared
    
    // MARK: - App State
    @State private var onboardingComplete = UserSettings.shared.hasCompletedOnboarding
    @State private var showProUpgrade = false
    
    
    init() {
        // Force dark mode
        UIView.appearance().overrideUserInterfaceStyle = .dark
        
        // Configure appearance
        configureAppearance()
    }
    
    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingComplete {
                    ReminderListView()
                        .environment(notificationManager)
                        .environment(mascotManager)
                        .environment(escalationManager)
                        .environment(buddyManager)
                        .environment(userSettings)
                } else {
                    OnboardingContainerView(onComplete: {
                        userSettings.hasCompletedOnboarding = true
                        onboardingComplete = true
                    })
                    .environment(notificationManager)
                    .environment(mascotManager)
                    .environment(userSettings)
                }
            }
            .sheet(isPresented: $showProUpgrade) {
                ProUpgradeView()
            }
            .onOpenURL { url in
                if url.scheme == "nag" && url.host == "upgrade" {
                    showProUpgrade = true
                }
            }
        }
        .modelContainer(for: Reminder.self)
    }
    
    // MARK: - Setup
    
    private func configureAppearance() {
        // Navigation bar
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = UIColor.systemBackground
        navAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.label
        ]
        navAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.label
        ]
        
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        
        // Tab bar (for future use)
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
    }
}

// MARK: - Onboarding Container

struct OnboardingContainerView: View {
    @Environment(UserSettings.self) private var settings
    @State private var currentPage = 0
    
    var onComplete: () -> Void
    
    var body: some View {
        TabView(selection: $currentPage) {
            OnboardingWelcomeView(onContinue: { currentPage = 1 })
                .tag(0)
            
            OnboardingOathView(onContinue: { currentPage = 2 })
                .tag(1)
            
            OnboardingPermissionsView(onContinue: { currentPage = 3 })
                .tag(2)
            
            OnboardingDefaultsView(onComplete: {
                settings.oathTakenDate = Date()
                onComplete()
            })
                .tag(3)
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .ignoresSafeArea()
        .animation(.easeInOut, value: currentPage)
    }
}

extension Notification.Name {
    static let showPaywall = Notification.Name("showPaywall")
}
