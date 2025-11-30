import SwiftUI
import SwiftData

struct ReminderListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Reminder.date) private var reminders: [Reminder]
    
    // Managers
    @Environment(NotificationManager.self) private var notificationManager
    @Environment(MascotManager.self) private var mascotManager
    @Environment(EscalationManager.self) private var escalationManager
    @Environment(BuddyMessageManager.self) private var buddyManager
    @Environment(UserSettings.self) private var settings
    
    // State
    @State private var showingAdd = false
    @State private var editingReminder: Reminder? = nil
    @State private var showEditSheet = false
    @State private var showSettings = false
    @State private var showCelebration = false
    @State private var celebrationType: KnightOverlayView.OverlayType?
    @State private var completedReminder: Reminder?
    @State private var showCompletedTasks = false
    
    // REMOVED: Cavalry SMS state - now handled automatically in CavalryAlertView
    
    // Filtered reminders
    private var activeReminders: [Reminder] {
        reminders.filter { !$0.isCompleted }
    }
    
    private var completedReminders: [Reminder] {
        reminders.filter { $0.isCompleted }.sorted { $0.date > $1.date }
    }
    
    private var overdueReminders: [Reminder] {
        activeReminders.filter { $0.isOverdue }
    }
    
    private var upcomingReminders: [Reminder] {
        activeReminders.filter { !$0.isOverdue }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(.systemBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Knight Header
                    knightHeader
                    
                    if activeReminders.isEmpty && completedReminders.isEmpty {
                        emptyState
                    } else {
                        reminderList
                    }
                }
                
                // Floating action button
                VStack {
                    Spacer()
                    addButton

                }
            }
            .navigationTitle("Nag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !completedReminders.isEmpty {
                        Button {
                            withAnimation {
                                showCompletedTasks.toggle()
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: showCompletedTasks ? "checkmark.circle.fill" : "checkmark.circle")
                                Text("\(completedReminders.count)")
                                    .font(.caption)
                            }
                            .foregroundColor(showCompletedTasks ? .green : .secondary)
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .sheet(isPresented: $showingAdd) {
                AddEditReminderView(onSave: handleReminderSaved)
            }
            .sheet(item: $editingReminder) { reminder in
                AddEditReminderView(reminderToEdit: reminder, onSave: handleReminderSaved)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            // REMOVED: SMS composer sheet - automatic SMS now handled in CavalryAlertView
            .fullScreenCover(isPresented: Binding(
                get: { buddyManager.showCavalryAlert },
                set: { if !$0 { buddyManager.cancelCavalryCountdown() } }
            )) {
                if let reminderId = buddyManager.activeCavalryReminderId,
                   let reminder = reminders.first(where: { $0.id == reminderId }),
                   let buddy = buddyManager.getBuddy(byId: reminder.buddyID) {
                    CavalryAlertView(
                        reminder: reminder,
                        buddy: buddy,
                        onComplete: {
                            buddyManager.cancelCavalryCountdown()
                            markDone(reminder)
                        },
                        onCancel: {
                            buddyManager.showCavalryAlert = false
                        }
                    )
                    .environment(buddyManager)
                }
            }
            .knightCelebration(
                isPresented: $showCelebration,
                type: celebrationType ?? .celebration(message: "Quest complete!"),
                customization: settings.knightCustomization
            )
            .onAppear {
                updateMascotState()
                setupNotificationHandlers()
                WidgetDataManager.shared.syncReminders(Array(reminders))
            }
            .onChange(of: reminders) { _, _ in
                updateMascotState()
            }
        }
    }
    
    // MARK: - Knight Header
    
    private var knightHeader: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                // Knight avatar
                KnightAvatarView(
                    preset: .medium,
                    mood: mascotManager.currentMood,
                    customization: settings.knightCustomization
                )
                
                // Message and stats
                VStack(alignment: .leading, spacing: 6) {
                    Text(settings.knightName)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(mascotManager.currentMessage)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    // Streak badge
                    if settings.streakCount > 0 && settings.isStreakActive {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .foregroundColor(.orange)
                            Text("\(settings.streakCount) day streak")
                                .font(.caption.bold())
                                .foregroundColor(.orange)
                        }
                    }
                }
                
                Spacer()
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemBackground))
            )
            .padding(.horizontal)
            
            // Status summary
            if !activeReminders.isEmpty {
                statusSummary
            }
        }
        .padding(.top, 16)
    }
    
    // MARK: - Status Summary
    
    private var statusSummary: some View {
        HStack(spacing: 20) {
            if !overdueReminders.isEmpty {
                statusBadge(
                    count: overdueReminders.count,
                    label: "Overdue",
                    color: .red,
                    icon: "exclamationmark.triangle.fill"
                )
            }
            
            let todayReminders = activeReminders.filter { Calendar.current.isDateInToday($0.date) && !$0.isOverdue }
            if !todayReminders.isEmpty {
                statusBadge(
                    count: todayReminders.count,
                    label: "Today",
                    color: .orange,
                    icon: "clock.fill"
                )
            }
            
            statusBadge(
                count: activeReminders.count,
                label: "Active",
                color: .blue,
                icon: "bell.fill"
            )
            
            Spacer()
        }
        .padding(.horizontal, 20)
    }
    
    private func statusBadge(count: Int, label: String, color: Color, icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
            Text("\(count)")
                .font(.caption.bold())
            Text(label)
                .font(.caption)
        }
        .foregroundColor(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.15))
        .clipShape(Capsule())
    }
    
    // MARK: - Reminder List
    
    private var reminderList: some View {
        List {
            // Overdue section
            if !overdueReminders.isEmpty {
                Section {
                    ForEach(overdueReminders.sorted { escalationManager.urgencyScore(for: $0) > escalationManager.urgencyScore(for: $1) }) { reminder in
                        reminderRow(reminder)
                    }
                } header: {
                    Label("Overdue", systemImage: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                }
            }
            
            // Upcoming section
            if !upcomingReminders.isEmpty {
                Section {
                    ForEach(upcomingReminders) { reminder in
                        reminderRow(reminder)
                    }
                } header: {
                    Label("Upcoming", systemImage: "clock")
                        .foregroundColor(.secondary)
                }
            }
            
            // Completed section (toggleable)
            if showCompletedTasks && !completedReminders.isEmpty {
                Section {
                    ForEach(completedReminders) { reminder in
                        completedReminderRow(reminder)
                    }
                    .onDelete(perform: deleteCompletedReminders)
                    
                    if completedReminders.count > 1 {
                        Button(role: .destructive) {
                            clearAllCompleted()
                        } label: {
                            HStack {
                                Spacer()
                                Label("Clear All Completed", systemImage: "trash")
                                    .font(.caption)
                                Spacer()
                            }
                        }
                    }
                } header: {
                    Label("Completed", systemImage: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private func reminderRow(_ reminder: Reminder) -> some View {
        ReminderRowView(
            reminder: reminder,
            onEdit: { startEditing(reminder) },
            onDelete: { deleteReminder(reminder) },
            onDone: { markDone(reminder) }
        )
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 4, leading: 10, bottom: 4, trailing: 10))
        .onTapGesture {
            startEditing(reminder)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                deleteReminder(reminder)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                markDone(reminder)
            } label: {
                Label("Done", systemImage: "checkmark")
            }
            .tint(.green)
        }
    }
    
    private func completedReminderRow(_ reminder: Reminder) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(reminder.title)
                    .font(.subheadline)
                    .strikethrough()
                    .foregroundColor(.secondary)
                
                Text(reminder.date.relativeString)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button {
                restoreReminder(reminder)
            } label: {
                Image(systemName: "arrow.uturn.backward.circle")
                    .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 20) {
            Spacer()
            
            KnightAvatarView(
                preset: .large,
                mood: .resting,
                customization: settings.knightCustomization
            )
            
            VStack(spacing: 8) {
                Text("No Quests Await")
                    .font(.title2.bold())
                    .foregroundColor(.primary)
                
                Text("\(settings.knightName) stands ready.\nTap + to create your first reminder.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Spacer()
            Spacer()
        }
        .padding()
    }
    
    // MARK: - Add Button
    
    private var addButton: some View {
        HStack {
            Spacer()
            Button {
                HapticManager.shared.buttonPop()
                showingAdd = true
            } label: {
                Image(systemName: "plus")
                    .font(.title.weight(.semibold))
                    .foregroundColor(.white)
                    .frame(width: 60, height: 60)
                    .background(
                        LinearGradient(
                            colors: [.blue, .blue.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())
                    .shadow(color: .blue.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 20)
        }
    }
    
    // MARK: - Actions

    private func startEditing(_ reminder: Reminder) {
        editingReminder = reminder
    }

    private func deleteReminder(_ reminder: Reminder) {
        HapticManager.shared.delete()
        
        // Cancel cavalry if active for this reminder
        buddyManager.cancelCavalryIfActive(for: reminder.id)
        
        // Cancel notifications
        Task {
            await notificationManager.cancelNotifications(for: reminder.id)
        }
        
        // Remove from escalation tracking
        escalationManager.removeState(for: reminder.id)
        
        // Delete from database
        context.delete(reminder)
        
        WidgetDataManager.shared.syncReminders(Array(reminders))
    }

    private func markDone(_ reminder: Reminder) {
        HapticManager.shared.celebration()
        
        // Cancel cavalry if active
        buddyManager.cancelCavalryIfActive(for: reminder.id)
        
        // Cancel notifications
        Task {
            await notificationManager.cancelNotifications(for: reminder.id)
        }
        
        // Update escalation state
        escalationManager.markCompleted(for: reminder.id)
        
        // Update stats
        settings.recordCompletion()
        
        // Update mascot
        mascotManager.celebrate(for: reminder)
        
        // Check for achievements
        checkAchievements(for: reminder)
        
        // Mark as completed
        reminder.isCompleted = true
        try? context.save()
        
        // Show celebration
        completedReminder = reminder
        celebrationType = .celebration(message: "You completed '\(reminder.title)'!")
        
        // Brief delay then show celebration
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            showCelebration = true
        }
        
        WidgetDataManager.shared.syncReminders(Array(reminders))
    }
    
    private func restoreReminder(_ reminder: Reminder) {
        HapticManager.shared.mediumTap()
        
        // Mark as not completed
        reminder.isCompleted = false
        
        // If the date is in the past, reschedule for 1 hour from now
        if reminder.date < Date() {
            reminder.date = Date().addingTimeInterval(3600)
        }
        
        try? context.save()
        
        // Re-register with escalation manager
        escalationManager.registerReminder(reminder)
        
        // Reschedule notifications
        Task {
            await notificationManager.scheduleReminder(reminder, knightName: settings.knightName)
        }
        
        // Update mascot
        updateMascotState()
        
        WidgetDataManager.shared.syncReminders(Array(reminders))
    }
    
    private func deleteCompletedReminders(at offsets: IndexSet) {
        HapticManager.shared.delete()
        for index in offsets {
            let reminder = completedReminders[index]
            context.delete(reminder)
        }
        try? context.save()
        
        WidgetDataManager.shared.syncReminders(Array(reminders))
    }
    
    private func clearAllCompleted() {
        HapticManager.shared.delete()
        for reminder in completedReminders {
            context.delete(reminder)
        }
        try? context.save()
        withAnimation {
            showCompletedTasks = false
        }
        
        WidgetDataManager.shared.syncReminders(Array(reminders))
    }
    
    private func handleReminderSaved(_ reminder: Reminder) {
        // Schedule notifications
        Task {
            await notificationManager.scheduleReminder(reminder, knightName: settings.knightName)
        }
        
        // Register with escalation manager
        escalationManager.registerReminder(reminder)
        
        // Update mascot
        updateMascotState()
        
        WidgetDataManager.shared.syncReminders(Array(reminders))
    }
    
    // REMOVED: handleSMSResult() - automatic SMS now handled in CavalryAlertView
    
    // MARK: - State Management
    
    private func updateMascotState() {
        mascotManager.updateMood(for: activeReminders)
    }
    
    private func setupNotificationHandlers() {
        // Handle completion from notification
        NotificationCenter.default.addObserver(
            forName: .reminderCompleted,
            object: nil,
            queue: .main
        ) { notification in
            if let reminderId = notification.userInfo?["reminderId"] as? UUID,
               let reminder = reminders.first(where: { $0.id == reminderId }) {
                markDone(reminder)
            }
        }
        
        // Handle snooze from notification
        NotificationCenter.default.addObserver(
            forName: .reminderSnoozed,
            object: nil,
            queue: .main
        ) { notification in
            if let reminderId = notification.userInfo?["reminderId"] as? UUID,
               let minutes = notification.userInfo?["minutes"] as? Int,
               let reminder = reminders.first(where: { $0.id == reminderId }) {
                handleSnooze(reminder, minutes: minutes)
            }
        }
        
        // REMOVED: .executeCavalrySMS handler - automatic SMS now handled in CavalryAlertView
    }
    
    private func handleSnooze(_ reminder: Reminder, minutes: Int) {
        HapticManager.shared.snooze()
        
        // Check snooze abuse
        let result = escalationManager.recordSnooze(for: reminder.id)
        
        switch result {
        case .warning(let count):
            print("⚠️ Snooze warning: \(count) snoozes for this reminder")
        case .critical(let count):
            print("🚨 Snooze critical: \(count) snoozes for this reminder")
        case .allowed:
            break
        }
        
        // Reschedule
        Task {
            await notificationManager.snoozeReminder(reminder, for: minutes, knightName: settings.knightName)
        }
    }
    
    // MARK: - Achievements
    
    private func checkAchievements(for reminder: Reminder) {
        // First quest
        if settings.totalCompletedReminders == 1 {
            settings.unlockAchievement(.firstQuest)
            celebrationType = .achievement(.firstQuest)
        }
        
        // Week warrior
        if settings.streakCount == 7 && !settings.isAchievementUnlocked(.weekWarrior) {
            settings.unlockAchievement(.weekWarrior)
            celebrationType = .achievement(.weekWarrior)
        }
        
        // Centurion
        if settings.totalCompletedReminders == 100 && !settings.isAchievementUnlocked(.centurion) {
            settings.unlockAchievement(.centurion)
            celebrationType = .achievement(.centurion)
        }
        
        // Nuclear
        if reminder.nagLevel >= 4 && !settings.isAchievementUnlocked(.nuclear) {
            settings.unlockAchievement(.nuclear)
        }
        
        // Night watch
        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 0 && hour < 5 && !settings.isAchievementUnlocked(.nightWatch) {
            settings.unlockAchievement(.nightWatch)
        }
    }
}
