import SwiftUI
import Combine

struct ReminderRowView: View {
    let reminder: Reminder
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onDone: () -> Void

    @State private var now = Date()

    // Animations
    @State private var isCompleting = false
    @State private var isDeleted = false
    @State private var shake = false
    @State private var showActions = false

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: 12) {
            // MARK: - Level Badge
            levelBadge
            
            // MARK: - Content
            VStack(alignment: .leading, spacing: 4) {
                Text(reminder.title)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    // Time indicator
                    HStack(spacing: 4) {
                        Image(systemName: reminder.isOverdue ? "exclamationmark.circle.fill" : "clock")
                            .font(.caption)
                        Text(nextNagText)
                            .font(.caption)
                    }
                    .foregroundColor(reminder.isOverdue ? .red : .secondary)
                    
                    // Nag level indicator (small)
//                    if reminder.nagLevel > 0 {
//                        Text(nagEmoji)
//                            .font(.caption)
//                    }
                }
            }

            Spacer()

            // MARK: - Action Buttons
            HStack(spacing: 24) {
                // Done button
                actionButton(
                    systemName: "checkmark.circle.fill",
                    color: .green
                ) {
                    HapticManager.shared.celebration()
                    withAnimation(.easeOut(duration: 0.2)) {
                        isCompleting = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        onDone()
                    }
                }

                // Edit button
//                actionButton(
//                    systemName: "pencil.circle.fill",
//                    color: .blue
//                ) {
//                    HapticManager.shared.mediumTap()
//                    onEdit()
//                }

                // Delete button
                actionButton(
                    systemName: "trash.circle.fill",
                    color: .red
                ) {
                    HapticManager.shared.delete()
                    withAnimation(.easeInOut(duration: 0.25)) {
                        isDeleted = true
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        onDelete()
                    }
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(.secondarySystemBackground))
                .shadow(color: reminder.isOverdue ? .red.opacity(0.2) : .black.opacity(0.05), radius: 4, x: 0, y: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(reminder.isOverdue ? Color.red.opacity(0.3) : Color.clear, lineWidth: 1)
        )
        .opacity(isCompleting || isDeleted ? 0.5 : 1)
        .offset(x: isDeleted ? -100 : (shake ? 4 : 0))
        .scaleEffect(isCompleting ? 0.95 : 1)
        .animation(.easeInOut(duration: 0.15), value: shake)
        .animation(.easeInOut(duration: 0.3), value: isDeleted)
        .animation(.easeInOut(duration: 0.3), value: isCompleting)
        .onReceive(timer) { now = $0 }
        .onAppear {
            if reminder.isOverdue {
                startShaking()
            }
        }
        .onChange(of: reminder.isOverdue) { _, isOverdue in
            if isOverdue {
                startShaking()
            } else {
                shake = false
            }
        }
    }
    
    // MARK: - Level Badge
    
    private var levelBadge: some View {
        VStack(spacing: 2) {
//            Text("Lv")
//                .font(.caption2.bold())
//                .foregroundColor(levelColor.opacity(0.8))
            Text("\(nagEmoji)")
                .font(.title3.bold())
                .foregroundColor(levelColor)
        }
        .frame(width: 40, height: 44)
        .background(levelColor.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
    
    // MARK: - Action Button
    
    private func actionButton(
        systemName: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            action()
        } label: {
            Image(systemName: systemName)
                .font(.title2)
                .foregroundColor(color)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Shake Animation
    
    private func startShaking() {
        guard !shake else { return }
        withAnimation(.easeInOut(duration: 0.1).repeatForever(autoreverses: true)) {
            shake = true
        }
    }

    // MARK: - Computed Properties
    
    private var levelColor: Color {
        switch reminder.nagLevel {
        case 0: return .blue
        case 1: return .green
        case 2: return .yellow
        case 3: return .orange
        case 4: return .red
        default: return .blue
        }
    }
    
    private var nagEmoji: String {
        switch reminder.nagLevel {
        case 0: return "🔔"
        case 1: return "😊"
        case 2: return "😤"
        case 3: return "📞"
        case 4: return "☢️"
        default: return ""
        }
    }

    private var nextNagText: String {
        let interval = reminder.date.timeIntervalSince(now)
        
        if interval <= 0 {
            let overdueMinutes = -interval / 60
            if overdueMinutes < 1 {
                return "Just now"
            } else if overdueMinutes < 60 {
                return "\(Int(overdueMinutes))m overdue"
            } else if overdueMinutes < 1440 {
                return "\(Int(overdueMinutes / 60))h overdue"
            } else {
                return "\(Int(overdueMinutes / 1440))d overdue"
            }
        }
        
        if interval < 60 {
            return "In \(Int(interval))s"
        }
        if interval < 3600 {
            return "In \(Int(interval / 60))m"
        }
        
        let calendar = Calendar.current
        
        if calendar.isDateInToday(reminder.date) {
            return "Today " + reminder.date.formatted(date: .omitted, time: .shortened)
        } else if calendar.isDateInTomorrow(reminder.date) {
            return "Tomorrow " + reminder.date.formatted(date: .omitted, time: .shortened)
        } else if interval < 7 * 24 * 3600 {
            return reminder.date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
        } else {
            return reminder.date.formatted(date: .abbreviated, time: .shortened)
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 12) {
        ReminderRowView(
            reminder: Reminder(
                title: "Call Mom",
                date: Date().addingTimeInterval(3600),
                nagLevel: 1
            ),
            onEdit: {},
            onDelete: {},
            onDone: {}
        )
        
        ReminderRowView(
            reminder: Reminder(
                title: "Take medication - this is a longer title to test wrapping",
                date: Date().addingTimeInterval(-600),
                nagLevel: 3
            ),
            onEdit: {},
            onDelete: {},
            onDone: {}
        )
        
        ReminderRowView(
            reminder: Reminder(
                title: "Submit report",
                date: Date().addingTimeInterval(86400),
                nagLevel: 4
            ),
            onEdit: {},
            onDelete: {},
            onDone: {}
        )
    }
    .padding()
    .background(Color(.systemBackground))
}

