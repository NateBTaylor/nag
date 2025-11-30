//
//  TextBuddySettingsView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI
import ContactsUI


struct TextBuddySettingsView: View {
    @State private var buddyManager = BuddyMessageManager.shared
    @State private var showAddBuddy = false
    @State private var editingBuddy: AccountabilityBuddy?
    
    var body: some View {
        List {
            // Info section
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "person.2.wave.2.fill")
                            .font(.title)
                            .foregroundColor(.blue)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Accountability Buddies")
                                .font(.headline)
                            Text("Your buddies will receive a text if you ignore a Nuclear (Level 4) reminder.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            
            // Buddies list
            Section {
                if buddyManager.buddies.isEmpty {
                    HStack {
                        Spacer()
                        VStack(spacing: 8) {
                            Image(systemName: "person.badge.plus")
                                .font(.title)
                                .foregroundColor(.secondary)
                            Text("No buddies yet")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 20)
                        Spacer()
                    }
                } else {
                    ForEach(buddyManager.buddies) { buddy in
                        buddyRow(buddy)
                    }
                    .onDelete(perform: deleteBuddies)
                }
                
                Button {
                    showAddBuddy = true
                } label: {
                    Label("Add Buddy", systemImage: "plus.circle.fill")
                }
            } header: {
                Text("Buddies")
            } footer: {
                if !buddyManager.buddies.isEmpty {
                    Text("Tap a buddy to edit. Swipe to delete.")
                }
            }
            
            // Settings section
            if !buddyManager.buddies.isEmpty {
                Section {
                    if let defaultBuddy = buddyManager.defaultBuddy {
                        HStack {
                            Text("Default Buddy")
                            Spacer()
                            Text(defaultBuddy.name)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    HStack {
                        Text("Rate Limit")
                        Spacer()
                        Text("3 texts/day per buddy")
                            .foregroundColor(.secondary)
                    }
                    
                    // Note: With Twilio, SMS is always available via API
                    // This check is now informational only
                } header: {
                    Text("Settings")
                } footer: {
                    Text("SMS messages are sent automatically via our secure server when cavalry is triggered.")
                }
            }
        }
        .navigationTitle("Accountability Buddies")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddBuddy) {
            AddEditBuddyView(buddy: nil) { newBuddy in
                buddyManager.addBuddy(newBuddy)
            }
        }
        .sheet(item: $editingBuddy) { buddy in
            AddEditBuddyView(buddy: buddy) { updatedBuddy in
                buddyManager.updateBuddy(updatedBuddy)
            }
        }
    }
    
    private func buddyRow(_ buddy: AccountabilityBuddy) -> some View {
        Button {
            editingBuddy = buddy
        } label: {
            HStack(spacing: 12) {
                Image(systemName: buddy.relationship.icon)
                    .font(.title2)
                    .foregroundColor(.blue)
                    .frame(width: 40)
                
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(buddy.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        if buddyManager.defaultBuddyId == buddy.id {
                            Text("Default")
                                .font(.caption2)
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue)
                                .clipShape(Capsule())
                        }
                    }
                    
                    Text(buddy.phoneNumber)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if buddy.quietHoursEnabled {
                        Text("Quiet: \(formatHour(buddy.quietHoursStart))-\(formatHour(buddy.quietHoursEnd))")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Status indicator
                VStack {
                    if buddy.isOptedIn {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else {
                        Image(systemName: "clock.fill")
                            .foregroundColor(.orange)
                    }
                    
                    Text("\(buddyManager.remainingAlerts(for: buddy)) left today")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    private func deleteBuddies(at offsets: IndexSet) {
        for index in offsets {
            let buddy = buddyManager.buddies[index]
            buddyManager.removeBuddy(buddy)
        }
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "ha"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date).lowercased()
    }
}

// MARK: - Add/Edit Buddy View

struct AddEditBuddyView: View {
    @Environment(\.dismiss) private var dismiss
    
    let buddy: AccountabilityBuddy?
    let onSave: (AccountabilityBuddy) -> Void
    
    @State private var name: String = ""
    @State private var phoneNumber: String = ""
    @State private var relationship: AccountabilityBuddy.Relationship = .friend
    @State private var message: String = AccountabilityBuddy.defaultMessageTemplate
    @State private var quietHoursEnabled: Bool = true
    @State private var quietHoursStart: Int = 22
    @State private var quietHoursEnd: Int = 8
    @State private var showContactPicker = false
    @State private var showTestMessageAlert = false
    @State private var testMessagePreview = ""
    @State private var isSendingTest = false
    @State private var testSendResult: String?
    
    var isEditing: Bool { buddy != nil }
    
    init(buddy: AccountabilityBuddy?, onSave: @escaping (AccountabilityBuddy) -> Void) {
        self.buddy = buddy
        self.onSave = onSave
        
        if let b = buddy {
            _name = State(initialValue: b.name)
            _phoneNumber = State(initialValue: b.phoneNumber)
            _relationship = State(initialValue: b.relationship)
            _message = State(initialValue: b.defaultMessage)
            _quietHoursEnabled = State(initialValue: b.quietHoursEnabled)
            _quietHoursStart = State(initialValue: b.quietHoursStart)
            _quietHoursEnd = State(initialValue: b.quietHoursEnd)
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                    
                    HStack {
                        TextField("Phone Number", text: $phoneNumber)
                            .keyboardType(.phonePad)
                        
                        Button {
                            showContactPicker = true
                        } label: {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .foregroundColor(.blue)
                        }
                    }
                    
                    Picker("Relationship", selection: $relationship) {
                        ForEach(AccountabilityBuddy.Relationship.allCases, id: \.self) { rel in
                            Label(rel.rawValue, systemImage: rel.icon)
                                .tag(rel)
                        }
                    }
                } header: {
                    Text("Contact Info")
                }
                
                Section {
                    TextEditor(text: $message)
                        .frame(minHeight: 100)
                    
                    Text("Use {USER} for your name, {TASK} for the reminder title")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("Reset to Default") {
                        message = AccountabilityBuddy.defaultMessageTemplate
                    }
                } header: {
                    Text("Message Template")
                }
                
                Section {
                    Toggle("Enable Quiet Hours", isOn: $quietHoursEnabled)
                    
                    if quietHoursEnabled {
                        Picker("Start", selection: $quietHoursStart) {
                            ForEach(0..<24, id: \.self) { hour in
                                Text(formatHour(hour)).tag(hour)
                            }
                        }
                        
                        Picker("End", selection: $quietHoursEnd) {
                            ForEach(0..<24, id: \.self) { hour in
                                Text(formatHour(hour)).tag(hour)
                            }
                        }
                    }
                } header: {
                    Text("Quiet Hours")
                } footer: {
                    Text("Your buddy won't receive texts during their quiet hours")
                }
                
                if isEditing {
                    Section {
                        Button {
                            sendTestMessage()
                        } label: {
                            HStack {
                                Text("Send Test Message")
                                Spacer()
                                if isSendingTest {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                }
                            }
                        }
                        .disabled(isSendingTest || phoneNumber.isEmpty)
                        
                        Button("Set as Default Buddy") {
                            if let buddy = buddy {
                                BuddyMessageManager.shared.setDefaultBuddy(buddy)
                            }
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Buddy" : "Add Buddy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .disabled(name.isEmpty || phoneNumber.isEmpty)
                }
            }
            .sheet(isPresented: $showContactPicker) {
                ContactPickerView { contact in
                    name = contact.name
                    phoneNumber = contact.phoneNumber
                }
            }
            .alert("Test Message", isPresented: $showTestMessageAlert) {
                Button("OK", role: .cancel) {
                    testSendResult = nil
                }
            } message: {
                if let result = testSendResult {
                    Text(result)
                }
            }
        }
    }
    
    private func save() {
        var newBuddy: AccountabilityBuddy
        
        if var existing = buddy {
            existing.name = name
            existing.phoneNumber = phoneNumber
            existing.relationship = relationship
            existing.defaultMessage = message
            existing.quietHoursEnabled = quietHoursEnabled
            existing.quietHoursStart = quietHoursStart
            existing.quietHoursEnd = quietHoursEnd
            newBuddy = existing
        } else {
            newBuddy = AccountabilityBuddy(
                name: name,
                phoneNumber: phoneNumber,
                relationship: relationship,
                defaultMessage: message
            )
            newBuddy.quietHoursEnabled = quietHoursEnabled
            newBuddy.quietHoursStart = quietHoursStart
            newBuddy.quietHoursEnd = quietHoursEnd
        }
        
        onSave(newBuddy)
        dismiss()
    }
    
    private func sendTestMessage() {
        guard !phoneNumber.isEmpty else { return }
        
        isSendingTest = true
        
        let phone = phoneNumber
        let buddyName = name
        let msg = "Hey \(name)! This is a test from Nag. \(UserSettings.shared.userName.isEmpty ? "Your friend" : UserSettings.shared.userName) has added you as an accountability buddy."
        
        DispatchQueue.global().async {
            let semaphore = DispatchSemaphore(value: 0)
            var success = false
            var errorMessage = ""
            
            Task {
                do {
                    try await CavalrySMSService.shared.sendSMS(to: phone, message: msg)
                    success = true
                } catch {
                    errorMessage = error.localizedDescription
                }
                semaphore.signal()
            }
            
            semaphore.wait()
            
            DispatchQueue.main.async {
                isSendingTest = false
                if success {
                    testSendResult = "Test message sent successfully to \(buddyName)!"
                    HapticManager.shared.success()
                } else {
                    testSendResult = "Failed to send: \(errorMessage)"
                    HapticManager.shared.error()
                }
                showTestMessageAlert = true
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

#Preview {
    NavigationStack {
        TextBuddySettingsView()
    }
}
