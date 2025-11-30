//
//  SettingsView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var settings = UserSettings.shared
    @State private var showKnightCustomization = false
    @State private var showBuddySettings = false
    @State private var showProUpgrade = false
    
    var body: some View {
        NavigationStack {
            List {
                // Knight Section
                Section {
                    NavigationLink {
                        MascotCustomizationView()
                    } label: {
                        HStack(spacing: 16) {
                            KnightAvatarView(
                                preset: .small,
                                mood: .vigilant,
                                customization: settings.knightCustomization
                            )
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(settings.knightName)
                                    .font(.headline)
                                Text("Customize your Knight")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    
                    HStack {
                        Label("Knight Name", systemImage: "person.fill")
                        Spacer()
                        TextField("Name", text: Binding(
                            get: { settings.knightName },
                            set: { settings.knightName = $0 }
                        ))
                        .multilineTextAlignment(.trailing)
                        .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Label("Your Name", systemImage: "person.text.rectangle")
                        Spacer()
                        TextField("Optional", text: Binding(
                            get: { settings.userName },
                            set: { settings.userName = $0 }
                        ))
                        .multilineTextAlignment(.trailing)
                        .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Knight")
                }
                
                // Defaults Section
                Section {
                    HStack {
                        Label("Default Nag Level", systemImage: "bell.badge")
                        Spacer()
                        Picker("Level", selection: Binding(
                            get: { settings.defaultNagLevel },
                            set: { settings.defaultNagLevel = $0 }
                        )) {
                            Text("Normal").tag(0)
                            Text("Gentle").tag(1)
                            Text("Persistent").tag(2)
                            Text("Urgent").tag(3)
                            Text("Nuclear").tag(4)
                        }
                        .pickerStyle(.menu)
                    }
                    
                    HStack {
                        Label("Default Interval", systemImage: "clock")
                        Spacer()
                        Picker("Interval", selection: Binding(
                            get: { settings.defaultNagInterval },
                            set: { settings.defaultNagInterval = $0 }
                        )) {
                            Text("1 min").tag(1)
                            Text("2 min").tag(2)
                            Text("5 min").tag(5)
                            Text("10 min").tag(10)
                            Text("15 min").tag(15)
                        }
                        .pickerStyle(.menu)
                    }
                } header: {
                    Text("Defaults")
                } footer: {
                    Text("These settings will be used when creating new reminders")
                }
                
                // Quiet Hours Section
                Section {
                    Toggle(isOn: Binding(
                        get: { settings.quietHoursEnabled },
                        set: { settings.quietHoursEnabled = $0 }
                    )) {
                        Label("Enable Quiet Hours", systemImage: "moon.fill")
                    }
                    
                    if settings.quietHoursEnabled {
                        HStack {
                            Label("Start", systemImage: "moon.zzz")
                            Spacer()
                            Picker("Start", selection: Binding(
                                get: { settings.quietHoursStart },
                                set: { settings.quietHoursStart = $0 }
                            )) {
                                ForEach(0..<24, id: \.self) { hour in
                                    Text(formatHour(hour)).tag(hour)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                        
                        HStack {
                            Label("End", systemImage: "sunrise")
                            Spacer()
                            Picker("End", selection: Binding(
                                get: { settings.quietHoursEnd },
                                set: { settings.quietHoursEnd = $0 }
                            )) {
                                ForEach(0..<24, id: \.self) { hour in
                                    Text(formatHour(hour)).tag(hour)
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                } header: {
                    Text("Quiet Hours")
                } footer: {
                    Text("Notifications will be silenced during quiet hours (except Critical/Nuclear levels)")
                }
                
                // Feedback Section
                Section {
                    Toggle(isOn: Binding(
                        get: { settings.hapticsEnabled },
                        set: { settings.hapticsEnabled = $0 }
                    )) {
                        Label("Haptic Feedback", systemImage: "iphone.radiowaves.left.and.right")
                    }
                    
                    Toggle(isOn: Binding(
                        get: { settings.soundEnabled },
                        set: { settings.soundEnabled = $0 }
                    )) {
                        Label("Sounds", systemImage: "speaker.wave.2.fill")
                    }
                    
                    Toggle(isOn: Binding(
                        get: { settings.badgeEnabled },
                        set: { settings.badgeEnabled = $0 }
                    )) {
                        Label("App Badge", systemImage: "app.badge")
                    }
                } header: {
                    Text("Feedback")
                }
                
                // Buddy Section
                Section {
                    NavigationLink {
                        TextBuddySettingsView()
                    } label: {
                        HStack {
                            Label("Accountability Buddies", systemImage: "person.2.fill")
                            Spacer()
                            Text("\(BuddyMessageManager.shared.buddies.count)")
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("Cavalry")
                } footer: {
                    Text("Buddies will be notified if you ignore Nuclear (Level 4) reminders")
                }
                
                // Stats Section
                Section {
                    HStack {
                        Label("Current Streak", systemImage: "flame.fill")
                        Spacer()
                        Text("\(settings.streakCount) days")
                            .foregroundColor(settings.isStreakActive ? .orange : .secondary)
                    }
                    
                    HStack {
                        Label("Total Completed", systemImage: "checkmark.circle.fill")
                        Spacer()
                        Text("\(settings.totalCompletedReminders)")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Label("Achievements", systemImage: "trophy.fill")
                        Spacer()
                        Text("\(settings.unlockedAchievements.count)/\(Achievement.allCases.count)")
                            .foregroundColor(.secondary)
                    }
                    
                    if let oathDate = settings.oathTakenDate {
                        HStack {
                            Label("Oath Taken", systemImage: "shield.fill")
                            Spacer()
                            Text(oathDate.formatted(date: .abbreviated, time: .omitted))
                                .foregroundColor(.secondary)
                        }
                    }
                } header: {
                    Text("Stats")
                }
                
                // Pro Section
                Section {
                    if settings.isPro {
                        HStack {
                            Label("Nag Pro", systemImage: "crown.fill")
                                .foregroundColor(.yellow)
                            Spacer()
                            Text("Active")
                                .foregroundColor(.green)
                        }
                    } else {
                        Button {
                            showProUpgrade = true
                        } label: {
                            HStack {
                                Label("Upgrade to Pro", systemImage: "crown.fill")
                                    .foregroundColor(.yellow)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Subscription")
                }
                
                // About Section
                Section {
                    HStack {
                        Label("Version", systemImage: "info.circle")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    
                    Link(destination: URL(string: "https://example.com/privacy")!) {
                        Label("Privacy Policy", systemImage: "hand.raised.fill")
                    }
                    
                    Link(destination: URL(string: "https://example.com/terms")!) {
                        Label("Terms of Service", systemImage: "doc.text.fill")
                    }
                } header: {
                    Text("About")
                }
                
                // Debug Section (for development)
                #if DEBUG
                Section {
                    Button("Reset Onboarding") {
                        settings.hasCompletedOnboarding = false
                    }
                    
                    Button("Add 10 to Streak") {
                        settings.streakCount += 10
                    }
                    
                    Button("Toggle Pro") {
                        settings.isPro.toggle()
                    }
                    
                    Button("Unlock All Achievements") {
                        Achievement.allCases.forEach { settings.unlockAchievement($0) }
                    }
                    
                    Button("Reset All Settings", role: .destructive) {
                        settings.resetToDefaults()
                    }
                } header: {
                    Text("Debug")
                }
                #endif
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showProUpgrade) {
                ProUpgradeView()
            }
        }
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date)
    }
}

// MARK: - Pro Upgrade View (Placeholder)

struct ProUpgradeView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.yellow)
                
                Text("Nag Pro")
                    .font(.largeTitle.bold())
                
                VStack(alignment: .leading, spacing: 16) {
                    featureRow("Urgent & Nuclear levels", icon: "bell.badge.fill")
                    featureRow("Unlimited Buddies", icon: "person.2.fill")
                    featureRow("Full Knight Customization", icon: "paintbrush.fill")
                    featureRow("Priority Support", icon: "star.fill")
                }
                .padding()
                
                Spacer()
                
                VStack(spacing: 12) {
                    Button {
                        // Purchase
                    } label: {
                        Text("$2.99/month")
                            .font(.headline)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.yellow)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    
                    Button {
                        // Purchase annual
                    } label: {
                        Text("$19.99/year (Save 44%)")
                            .font(.subheadline)
                            .foregroundColor(.yellow)
                    }
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 30)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
    
    private func featureRow(_ text: String, icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.yellow)
                .frame(width: 30)
            Text(text)
        }
    }
}

#Preview {
    SettingsView()
}
