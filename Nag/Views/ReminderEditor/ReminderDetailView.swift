//
//  ReminderDetailView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// Detail view for a single reminder (for future navigation-based flow)
struct ReminderDetailView: View {
    let reminder: Reminder
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text(reminder.title)
                        .font(.title.bold())
                    
                    if let note = reminder.note, !note.isEmpty {
                        Text(note)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                }
                
                Divider()
                
                // Status
                VStack(alignment: .leading, spacing: 16) {
                    detailRow("Status", value: reminder.isCompleted ? "Completed" : (reminder.isOverdue ? "Overdue" : "Pending"))
                    detailRow("Due", value: reminder.date.formatted(date: .complete, time: .shortened))
                    detailRow("Nag Level", value: nagLevelName)
                    detailRow("Created", value: reminder.createdAt.formatted(date: .abbreviated, time: .shortened))
                }
                
                // Nag level indicator
                HStack {
                    Text(nagEmoji)
                        .font(.system(size: 40))
                    
                    VStack(alignment: .leading) {
                        Text(nagLevelName)
                            .font(.headline)
                            .foregroundColor(nagColor)
                        Text(nagDescription)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(nagColor.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                Spacer()
            }
            .padding()
        }
        .navigationTitle("Reminder Details")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func detailRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
    }
    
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
        case 0: return "Single notification"
        case 1: return "Gentle repeated reminders"
        case 2: return "Persistent with increasing urgency"
        case 3: return "Won't stop until you respond"
        case 4: return "Maximum + buddy notification"
        default: return ""
        }
    }
}
