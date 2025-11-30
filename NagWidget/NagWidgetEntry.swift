//
//  NagWidget.swift
//  NagWidget
//
//  Created by Michael Taylor
//

import WidgetKit
import SwiftUI

// MARK: - Widget Data Models

struct WidgetReminderData: Codable, Identifiable {
    let id: UUID
    let title: String
    let date: Date
    let nagLevel: Int
    let isCompleted: Bool
    
    var isOverdue: Bool {
        date < Date() && !isCompleted
    }
}

// MARK: - Timeline Provider

struct NagWidgetProvider: TimelineProvider {
    
    private let appGroupID = "group.com.michaeltaylor.nag"
    
    func placeholder(in context: Context) -> NagWidgetEntry {
        NagWidgetEntry(
            date: Date(),
            reminders: [
                WidgetReminderData(id: UUID(), title: "Take medication", date: Date().addingTimeInterval(3600), nagLevel: 2, isCompleted: false),
                WidgetReminderData(id: UUID(), title: "Call Mom", date: Date().addingTimeInterval(7200), nagLevel: 1, isCompleted: false)
            ],
            knightMood: "vigilant",
            knightName: "Sir Nags-a-Lot",
            streakCount: 5,
            isPro: true
        )
    }
    
    func getSnapshot(in context: Context, completion: @escaping (NagWidgetEntry) -> Void) {
        let entry = loadEntry()
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<NagWidgetEntry>) -> Void) {
        let entry = loadEntry()
        
        let nextUpdate: Date
        let activeReminders = entry.reminders.filter { !$0.isCompleted }
        
        if let nextReminder = activeReminders.first(where: { $0.date > Date() }) {
            nextUpdate = nextReminder.date.addingTimeInterval(60)
        } else {
            nextUpdate = Date().addingTimeInterval(15 * 60)
        }
        
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }
    
    private func loadEntry() -> NagWidgetEntry {
        let sharedDefaults = UserDefaults(suiteName: appGroupID)
        
        var reminders: [WidgetReminderData] = []
        if let data = sharedDefaults?.data(forKey: "widgetReminders"),
           let decoded = try? JSONDecoder().decode([WidgetReminderData].self, from: data) {
            reminders = decoded.filter { !$0.isCompleted }.sorted { $0.date < $1.date }
        }
        
        let knightMood = sharedDefaults?.string(forKey: "widgetKnightMood") ?? calculateMood(for: reminders)
        let knightName = sharedDefaults?.string(forKey: "knightName") ?? "Sir Nags-a-Lot"
        let streakCount = sharedDefaults?.integer(forKey: "streakCount") ?? 0
        let isPro = sharedDefaults?.bool(forKey: "isPro") ?? false
        
        return NagWidgetEntry(
            date: Date(),
            reminders: reminders,
            knightMood: knightMood,
            knightName: knightName,
            streakCount: streakCount,
            isPro: isPro
        )
    }
    
    private func calculateMood(for reminders: [WidgetReminderData]) -> String {
        let overdue = reminders.filter { $0.isOverdue }
        let urgent = reminders.filter { $0.nagLevel >= 3 }
        let upcoming = reminders.filter { $0.date > Date() && $0.date.timeIntervalSinceNow < 3600 }
        
        if overdue.count > 3 || overdue.contains(where: { $0.nagLevel >= 3 }) {
            return "distressed"
        } else if !overdue.isEmpty {
            return "concerned"
        } else if !upcoming.isEmpty || !urgent.isEmpty {
            return "alert"
        } else if reminders.isEmpty {
            return "resting"
        }
        return "vigilant"
    }
}

// MARK: - Timeline Entry

struct NagWidgetEntry: TimelineEntry {
    let date: Date
    let reminders: [WidgetReminderData]
    let knightMood: String
    let knightName: String
    let streakCount: Int
    let isPro: Bool
}

// MARK: - Widget Views

struct NagWidgetEntryView: View {
    var entry: NagWidgetEntry
    @Environment(\.widgetFamily) var family
    
    var body: some View {
        if entry.isPro {
            switch family {
            case .systemSmall:
                NagWidgetSmallView(entry: entry)
            case .systemMedium:
                NagWidgetMediumView(entry: entry)
            default:
                NagWidgetSmallView(entry: entry)
            }
        } else {
            switch family {
            case .systemSmall:
                PaywallSmallView()
            default:
                PaywallMediumView()
            }
        }
    }
}

// MARK: - Small Widget

struct NagWidgetSmallView: View {
    let entry: NagWidgetEntry
    
    private var overdueCount: Int {
        entry.reminders.filter { $0.isOverdue }.count
    }
    
    private var activeCount: Int {
        entry.reminders.filter { !$0.isCompleted }.count
    }
    
    private var nextReminder: WidgetReminderData? {
        entry.reminders.first { !$0.isCompleted }
    }
    
    var body: some View {
        if let reminder = nextReminder {
            VStack(alignment: .leading, spacing: 8) {
                // Top row: Knight icon + status
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(moodColor.opacity(0.3))
                            .frame(width: 36, height: 36)
                        
                        Image(systemName: "shield.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(moodColor)
                    }
                    
                    Spacer()
                    
                    if overdueCount > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption2)
                            Text("\(overdueCount)")
                                .font(.caption2.bold())
                        }
                        .foregroundColor(.red)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.red.opacity(0.2))
                        .clipShape(Capsule())
                    }
                }
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(reminder.title)
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                        .lineLimit(2)
                    
                    HStack(spacing: 4) {
                        Circle()
                            .fill(levelColor(reminder.nagLevel))
                            .frame(width: 6, height: 6)
                        
                        Text(formatTime(reminder.date))
                            .font(.caption)
                            .foregroundColor(reminder.isOverdue ? .red : .gray)
                    }
                }
                
                if entry.streakCount > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.caption2)
                            .foregroundColor(.orange)
                        Text("\(entry.streakCount)d")
                            .font(.caption2.bold())
                            .foregroundColor(.orange)
                    }
                }
            }
        } else {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.2))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: "shield.fill")
                        .font(.title2)
                        .foregroundColor(.green)
                }
                
                Text("All clear!")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                
                if entry.streakCount > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                        Text("\(entry.streakCount) day streak")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
            }
        }
    }
    
    private var moodColor: Color {
        switch entry.knightMood {
        case "distressed": return .red
        case "concerned": return .orange
        case "alert": return .yellow
        case "proud", "celebrating": return .green
        default: return .blue
        }
    }
    
    private func levelColor(_ level: Int) -> Color {
        switch level {
        case 0: return .blue
        case 1: return .green
        case 2: return .yellow
        case 3: return .orange
        case 4: return .red
        default: return .blue
        }
    }
    
    private func formatTime(_ date: Date) -> String {
        if date < Date() {
            let minutes = Int(-date.timeIntervalSinceNow / 60)
            if minutes < 60 {
                return "\(minutes)m overdue"
            } else {
                return "\(minutes / 60)h overdue"
            }
        }
        
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return date.formatted(date: .omitted, time: .shortened)
        } else if calendar.isDateInTomorrow(date) {
            return "Tomorrow"
        } else {
            return date.formatted(.dateTime.weekday(.abbreviated))
        }
    }
}

// MARK: - Medium Widget

struct NagWidgetMediumView: View {
    let entry: NagWidgetEntry
    
    private var overdueReminders: [WidgetReminderData] {
        entry.reminders.filter { $0.isOverdue }
    }
    
    private var upcomingReminders: [WidgetReminderData] {
        entry.reminders.filter { !$0.isOverdue && !$0.isCompleted }
    }
    
    private var activeCount: Int {
        entry.reminders.filter { !$0.isCompleted }.count
    }
    
    private var displayReminders: [WidgetReminderData] {
        let sorted = (overdueReminders + upcomingReminders)
        return Array(sorted.prefix(4))
    }
    
    var body: some View {
        if entry.reminders.isEmpty {
            emptyStateView
        } else {
            HStack(spacing: 12) {
                leftColumn
                
                Rectangle()
                    .fill(Color.white.opacity(0.15))
                    .frame(width: 1)
                
                rightColumn
            }
        }
    }
    
    private var emptyStateView: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.2))
                    .frame(width: 60, height: 60)
                
                Image(systemName: "shield.fill")
                    .font(.title)
                    .foregroundColor(.green)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("All quests complete!")
                    .font(.headline)
                    .foregroundColor(.white)
                
                Text(knightCommentary)
                    .font(.caption)
                    .foregroundColor(.gray)
                    .lineLimit(2)
                
                if entry.streakCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .foregroundColor(.orange)
                        Text("\(entry.streakCount) day streak")
                            .foregroundColor(.orange)
                    }
                    .font(.caption.bold())
                    .padding(.top, 2)
                }
            }
            
            Spacer()
        }
    }
    
    private var leftColumn: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(moodColor.opacity(0.25))
                    .frame(width: 50, height: 50)
                
                Image(systemName: "shield.fill")
                    .font(.title2)
                    .foregroundColor(moodColor)
            }
            
            VStack(spacing: 4) {
                if overdueReminders.count > 0 {
                    statusChip(
                        count: overdueReminders.count,
                        color: .red,
                        icon: "exclamationmark.triangle.fill"
                    )
                }
                
                statusChip(
                    count: activeCount,
                    color: .blue,
                    icon: "bell.fill"
                )
            }
            
            Spacer()
            
            if entry.streakCount > 0 {
                HStack(spacing: 2) {
                    Image(systemName: "flame.fill")
                        .font(.caption2)
                    Text("\(entry.streakCount)")
                        .font(.caption2.bold())
                }
                .foregroundColor(.orange)
            }
        }
        .frame(width: 70)
    }
    
    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(knightCommentary)
                .font(.caption)
                .foregroundColor(.gray)
                .lineLimit(1)
                .padding(.bottom, 2)
            
            ForEach(displayReminders) { reminder in
                reminderRow(reminder)
            }
            
            if entry.reminders.count > 4 {
                Text("+\(entry.reminders.count - 4) more")
                    .font(.caption2)
                    .foregroundColor(.gray)
            }
            
            Spacer(minLength: 0)
        }
    }
    
    private func statusChip(count: Int, color: Color, icon: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 8))
            Text("\(count)")
                .font(.caption2.bold())
        }
        .foregroundColor(color)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(color.opacity(0.2))
        .clipShape(Capsule())
    }
    
    private func reminderRow(_ reminder: WidgetReminderData) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(levelColor(reminder.nagLevel))
                .frame(width: 8, height: 8)
            
            Text(reminder.title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(reminder.isOverdue ? .red : .white)
                .lineLimit(1)
            
            Spacer()
            
            Text(formatTimeShort(reminder.date))
                .font(.caption2)
                .foregroundColor(reminder.isOverdue ? .red : .gray)
        }
    }
    
    private var knightCommentary: String {
        if overdueReminders.count > 2 {
            return "My liege, urgent matters await!"
        } else if overdueReminders.count > 0 {
            return "A task requires your attention."
        } else if upcomingReminders.first?.date.timeIntervalSinceNow ?? 9999 < 3600 {
            return "The hour approaches!"
        } else if entry.reminders.isEmpty {
            return "The realm is at peace."
        } else if entry.streakCount >= 7 {
            return "Your dedication inspires me!"
        } else {
            return "Standing guard over your quests."
        }
    }
    
    private var moodColor: Color {
        switch entry.knightMood {
        case "distressed": return .red
        case "concerned": return .orange
        case "alert": return .yellow
        case "proud", "celebrating": return .green
        default: return .blue
        }
    }
    
    private func levelColor(_ level: Int) -> Color {
        switch level {
        case 0: return .blue
        case 1: return .green
        case 2: return .yellow
        case 3: return .orange
        case 4: return .red
        default: return .blue
        }
    }
    
    private func formatTimeShort(_ date: Date) -> String {
        if date < Date() {
            let minutes = Int(-date.timeIntervalSinceNow / 60)
            if minutes < 60 {
                return "\(minutes)m ago"
            } else {
                return "\(minutes / 60)h ago"
            }
        }
        return date.formatted(date: .omitted, time: .shortened)
    }
}

// MARK: - Paywall Views

struct PaywallSmallView: View {
    var body: some View {
        Link(destination: URL(string: "nag://upgrade")!) {
            VStack(spacing: 10) {
                Image(systemName: "crown.fill")
                    .font(.largeTitle)
                    .foregroundColor(.yellow)
                
                Text("Unlock Widget")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                
                Text("Upgrade to Pro")
                    .font(.caption)
                    .foregroundColor(.yellow)
            }
        }
    }
}

struct PaywallMediumView: View {
    var body: some View {
        Link(destination: URL(string: "nag://upgrade")!) {
            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(Color.yellow.opacity(0.2))
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: "crown.fill")
                        .font(.title)
                        .foregroundColor(.yellow)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Unlock Home Screen Widget")
                        .font(.headline)
                        .foregroundColor(.white)
                    
                    Text("See your reminders at a glance with Nag Pro")
                        .font(.caption)
                        .foregroundColor(.gray)
                    
                    Text("Upgrade Now →")
                        .font(.caption.bold())
                        .foregroundColor(.yellow)
                        .padding(.top, 4)
                }
                
                Spacer()
            }
        }
    }
}

// MARK: - Widget Configuration

struct NagWidget: Widget {
    let kind: String = "NagWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NagWidgetProvider()) { entry in
            NagWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(red: 0.08, green: 0.08, blue: 0.12)
                }
        }
        .configurationDisplayName("Nag Reminders")
        .description("Keep your quests in sight with your loyal Knight.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Preview

#Preview(as: .systemSmall) {
    NagWidget()
} timeline: {
    NagWidgetEntry(
        date: Date(),
        reminders: [
            WidgetReminderData(id: UUID(), title: "Take medication", date: Date().addingTimeInterval(-300), nagLevel: 3, isCompleted: false),
            WidgetReminderData(id: UUID(), title: "Call Mom", date: Date().addingTimeInterval(3600), nagLevel: 1, isCompleted: false)
        ],
        knightMood: "concerned",
        knightName: "Sir Nags-a-Lot",
        streakCount: 5,
        isPro: true
    )
}

#Preview(as: .systemMedium) {
    NagWidget()
} timeline: {
    NagWidgetEntry(
        date: Date(),
        reminders: [
            WidgetReminderData(id: UUID(), title: "Take medication", date: Date().addingTimeInterval(-300), nagLevel: 3, isCompleted: false),
            WidgetReminderData(id: UUID(), title: "Call Mom", date: Date().addingTimeInterval(3600), nagLevel: 1, isCompleted: false),
            WidgetReminderData(id: UUID(), title: "Submit report", date: Date().addingTimeInterval(7200), nagLevel: 2, isCompleted: false),
            WidgetReminderData(id: UUID(), title: "Gym session", date: Date().addingTimeInterval(10800), nagLevel: 1, isCompleted: false)
        ],
        knightMood: "concerned",
        knightName: "Sir Nags-a-Lot",
        streakCount: 12,
        isPro: true
    )
}
