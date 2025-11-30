import SwiftUI
import SwiftData

struct AddEditReminderView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @Bindable var reminder: Reminder
    private var isNew: Bool
    var onSave: ((Reminder) -> Void)?
    
    // UI State
    @State private var showingDatePicker = false
    @FocusState private var titleFocused: Bool

    // MARK: Init
    init(reminderToEdit: Reminder? = nil, onSave: ((Reminder) -> Void)? = nil) {
        if let existing = reminderToEdit {
            _reminder = Bindable(existing)
            self.isNew = false
        } else {
            // NEW reminder with smart defaults
            let defaults = UserSettings.shared
            let new = Reminder(
                title: "",
                note: "",
                date: Date().addingTimeInterval(3600), // 1 hour from now
                nagLevel: defaults.defaultNagLevel,
                nagInterval: defaults.defaultNagInterval * 60, // Convert minutes to seconds
                escalate: false
            )
            _reminder = Bindable(new)
            self.isNew = true
        }
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Title Section
                    titleSection
                    
                    // Date/Time Section
                    dateSection
                    
                    // Nag Level Section
                    nagLevelSection
                    
                    // Notes Section
                    notesSection
                    
                    // Buddy Section (for level 4)
                    if reminder.nagLevel >= 4 {
                        buddySection
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(isNew ? "New Quest" : "Edit Quest")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        HapticManager.shared.lightTap()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .fontWeight(.semibold)
                    .disabled(reminder.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if isNew {
                    titleFocused = true
                }
            }
        }
    }
    
    // MARK: - Title Section
    
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("What needs to be done?", systemImage: "flag.fill")
                .font(.subheadline.bold())
                .foregroundColor(.secondary)
            
            TextField("Enter your task...", text: $reminder.title)
                .font(.title3)
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .focused($titleFocused)
        }
    }
    
    // MARK: - Date Section
    
    private var dateSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("When?", systemImage: "clock.fill")
                .font(.subheadline.bold())
                .foregroundColor(.secondary)
            
            VStack(spacing: 12) {
                // Quick presets
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        quickTimeButton("5 min", interval: 5 * 60)
                        quickTimeButton("15 min", interval: 15 * 60)
                        quickTimeButton("30 min", interval: 30 * 60)
                        quickTimeButton("1 hour", interval: 60 * 60)
                        quickTimeButton("Tomorrow 9am", date: tomorrowAt9())
                    }
                }
                
                // Date picker
                DatePicker(
                    "Alert Time",
                    selection: $reminder.date,
                    in: Date()...,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)
                .padding()
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
    
    private func quickTimeButton(_ label: String, interval: TimeInterval? = nil, date: Date? = nil) -> some View {
        Button {
            HapticManager.shared.selection()
            if let interval = interval {
                reminder.date = Date().addingTimeInterval(interval)
            } else if let date = date {
                reminder.date = date
            }
        } label: {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color(.systemBackground))
                .clipShape(Capsule())
        }
    }
    
    private func tomorrowAt9() -> Date {
        let calendar = Calendar.current
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: Date())!
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow)!
    }
    
    // MARK: - Nag Level Section
    
    private var nagLevelSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("How persistent?", systemImage: "bell.badge.fill")
                .font(.subheadline.bold())
                .foregroundColor(.secondary)
            
            VStack(spacing: 16) {
                // Emoji and description
                HStack(spacing: 16) {
                    Text(nagEmoji)
                        .font(.system(size: 60))
                        .animation(.spring(response: 0.3), value: reminder.nagLevel)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(nagLevelName)
                            .font(.title3.bold())
                            .foregroundColor(nagColor)
                        
                        Text(nagDescription)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    Spacer()
                }
                
                // Slider
                VStack(spacing: 4) {
                    HStack {
                        Text("🔔")
                            .font(.caption)
                        Slider(
                            value: Binding(
                                get: { Double(reminder.nagLevel) },
                                set: {
                                    reminder.nagLevel = Int($0)
                                    HapticManager.shared.nagLevelChange()
                                }
                            ),
                            in: 0...4,
                            step: 1
                        )
                        .tint(nagColor)
                        Text("☢️")
                            .font(.caption)
                    }
                    
                    // Level indicators
                    HStack {
                        ForEach(0..<5) { level in
                            Circle()
                                .fill(level <= reminder.nagLevel ? nagColor : Color.gray.opacity(0.3))
                                .frame(width: 8, height: 8)
                            if level < 4 { Spacer() }
                        }
                    }
                    .padding(.horizontal, 20)
                }
                
                // Interval stepper (only for levels > 0)
                if reminder.nagLevel > 0 {
                    Divider()
                    
                    HStack {
                        Text("Remind every")
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Picker("Interval", selection: Binding(
                            get: { reminder.nagInterval / 60 }, // Convert to minutes
                            set: { reminder.nagInterval = $0 * 60 } // Store as seconds
                        )) {
                            Text("1 min").tag(1)
                            Text("2 min").tag(2)
                            Text("5 min").tag(5)
                            Text("10 min").tag(10)
                            Text("15 min").tag(15)
                            Text("30 min").tag(30)
                        }
                        .pickerStyle(.menu)
                        .tint(nagColor)
                    }
                }
                
                // Pro badge for level 3-4
                if reminder.nagLevel >= 3 && !UserSettings.shared.isPro {
                    HStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .foregroundColor(.yellow)
                        Text("Level \(reminder.nagLevel) features require Nag Pro")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(Color.yellow.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    // MARK: - Notes Section
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Notes (optional)", systemImage: "note.text")
                .font(.subheadline.bold())
                .foregroundColor(.secondary)
            
            TextField("Add details...", text: Binding(
                get: { reminder.note ?? "" },
                set: { reminder.note = $0.isEmpty ? nil : $0 }
            ), axis: .vertical)
            .lineLimit(3...6)
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    // MARK: - Buddy Section
    
    private var buddySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Accountability Buddy", systemImage: "person.2.fill")
                .font(.subheadline.bold())
                .foregroundColor(.secondary)
            
            VStack(spacing: 12) {
                // Warning banner
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    
                    Text("At Level 4, if you don't respond within 60 seconds, your buddy will be texted.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(10)
                .background(Color.orange.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                // Buddy picker
                if BuddyMessageManager.shared.buddies.isEmpty {
                    // No buddies - prompt to add
                    NavigationLink {
                        TextBuddySettingsView()
                    } label: {
                        HStack {
                            Image(systemName: "person.badge.plus")
                                .font(.title2)
                                .foregroundColor(.blue)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Add Accountability Buddy")
                                    .font(.subheadline.bold())
                                    .foregroundColor(.primary)
                                Text("Required for Level 4 reminders")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                } else {
                    // Buddy selection
                    VStack(spacing: 8) {
                        ForEach(BuddyMessageManager.shared.buddies) { buddy in
                            buddySelectionRow(buddy)
                        }
                        
                        // Add more buddies link
                        NavigationLink {
                            TextBuddySettingsView()
                        } label: {
                            HStack {
                                Image(systemName: "plus.circle")
                                    .foregroundColor(.blue)
                                Text("Manage Buddies")
                                    .font(.caption)
                                    .foregroundColor(.blue)
                            }
                        }
                        .padding(.top, 4)
                    }
                }
                
                // Custom message (optional)
                if selectedBuddy != nil {
                    Divider()
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Custom Message")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            if reminder.customBuddyMessage != nil {
                                Button("Reset") {
                                    reminder.customBuddyMessage = nil
                                }
                                .font(.caption)
                            }
                        }
                        
                        TextField(
                            "Use default message",
                            text: Binding(
                                get: { reminder.customBuddyMessage ?? "" },
                                set: { reminder.customBuddyMessage = $0.isEmpty ? nil : $0 }
                            ),
                            axis: .vertical
                        )
                        .font(.caption)
                        .lineLimit(2...4)
                        .padding(8)
                        .background(Color(.tertiarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        
                        Text("Use {TASK} for reminder title, {USER} for your name")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    private func buddySelectionRow(_ buddy: AccountabilityBuddy) -> some View {
        let isSelected = reminder.buddyID == buddy.id.uuidString ||
            (reminder.buddyID == nil && BuddyMessageManager.shared.defaultBuddyId == buddy.id)
        
        return Button {
            HapticManager.shared.selection()
            reminder.buddyID = buddy.id.uuidString
        } label: {
            HStack(spacing: 12) {
                // Selection indicator
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .green : .gray)
                    .font(.title3)
                
                // Buddy icon
                Image(systemName: buddy.relationship.icon)
                    .foregroundColor(.blue)
                    .frame(width: 24)
                
                // Buddy info
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(buddy.name)
                            .font(.subheadline.bold())
                            .foregroundColor(.primary)
                        
                        if BuddyMessageManager.shared.defaultBuddyId == buddy.id {
                            Text("Default")
                                .font(.caption2)
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue)
                                .clipShape(Capsule())
                        }
                        
                        if !buddy.isOptedIn {
                            Text("Pending")
                                .font(.caption2)
                                .foregroundColor(.orange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.2))
                                .clipShape(Capsule())
                        }
                    }
                    
                    Text(buddy.phoneNumber)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Remaining alerts today
                VStack(alignment: .trailing) {
                    Text("\(BuddyMessageManager.shared.remainingAlerts(for: buddy))")
                        .font(.caption.bold())
                        .foregroundColor(BuddyMessageManager.shared.remainingAlerts(for: buddy) > 0 ? .green : .red)
                    Text("left today")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? Color.green.opacity(0.1) : Color(.tertiarySystemBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? Color.green.opacity(0.5) : Color.clear, lineWidth: 1)
            )
        }
    }
    
    private var selectedBuddy: AccountabilityBuddy? {
        if let buddyID = reminder.buddyID {
            return BuddyMessageManager.shared.buddies.first { $0.id.uuidString == buddyID }
        }
        return BuddyMessageManager.shared.defaultBuddy
    }
    
    // MARK: Nag Level UI Helpers
    
    private var nagEmoji: String {
        switch reminder.nagLevel {
        case 0: return "🔔"
        case 1: return "😊"
        case 2: return "😤"
        case 3: return "📞"
        case 4: return "☢️"
        default: return "🔔"
        }
    }
    
    private var nagLevelName: String {
        switch reminder.nagLevel {
        case 0: return "Normal"
        case 1: return "Gentle"
        case 2: return "Persistent"
        case 3: return "Urgent"
        case 4: return "Nuclear"
        default: return "Normal"
        }
    }
    
    private var nagColor: Color {
        switch reminder.nagLevel {
        case 0: return .blue
        case 1: return .green
        case 2: return .yellow
        case 3: return .orange
        case 4: return .red
        default: return .blue
        }
    }
    
    private var nagDescription: String {
        switch reminder.nagLevel {
        case 0: return "Single notification only"
        case 1: return "Gentle repeated reminders"
        case 2: return "Persistent notifications with increasing urgency"
        case 3: return "Won't stop until you respond"
        case 4: return "Maximum urgency + texts your accountability buddy"
        default: return ""
        }
    }

    // MARK: Save logic
    private func save() {
        HapticManager.shared.success()
        
        // Trim whitespace
        reminder.title = reminder.title.trimmingCharacters(in: .whitespaces)
        
        if isNew {
            context.insert(reminder)
        }

        try? context.save()
        
        // Notify parent
        onSave?(reminder)
        
        dismiss()
    }
}

