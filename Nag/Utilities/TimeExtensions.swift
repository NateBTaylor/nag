//
//  TimeExtensions.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation

// MARK: - Date Extensions

extension Date {
    
    /// Returns a human-readable relative time string
    var relativeString: String {
        let interval = self.timeIntervalSinceNow
        
        if interval <= 0 {
            // Past
            let elapsed = -interval
            if elapsed < 60 {
                return "Just now"
            } else if elapsed < 3600 {
                let minutes = Int(elapsed / 60)
                return "\(minutes) min ago"
            } else if elapsed < 86400 {
                let hours = Int(elapsed / 3600)
                return "\(hours) hour\(hours == 1 ? "" : "s") ago"
            } else {
                let days = Int(elapsed / 86400)
                return "\(days) day\(days == 1 ? "" : "s") ago"
            }
        } else {
            // Future
            if interval < 60 {
                return "In \(Int(interval)) sec"
            } else if interval < 3600 {
                let minutes = Int(interval / 60)
                return "In \(minutes) min"
            } else if interval < 86400 {
                let hours = Int(interval / 3600)
                return "In \(hours) hour\(hours == 1 ? "" : "s")"
            } else {
                let days = Int(interval / 86400)
                return "In \(days) day\(days == 1 ? "" : "s")"
            }
        }
    }
    
    /// Returns a smart formatted string based on how far the date is
    var smartFormatted: String {
        let calendar = Calendar.current
        let now = Date()
        
        if calendar.isDateInToday(self) {
            return "Today at " + self.formatted(date: .omitted, time: .shortened)
        } else if calendar.isDateInTomorrow(self) {
            return "Tomorrow at " + self.formatted(date: .omitted, time: .shortened)
        } else if calendar.isDateInYesterday(self) {
            return "Yesterday at " + self.formatted(date: .omitted, time: .shortened)
        } else if let daysUntil = calendar.dateComponents([.day], from: now, to: self).day,
                  daysUntil > 0 && daysUntil < 7 {
            // Within a week
            return self.formatted(.dateTime.weekday(.wide).hour().minute())
        } else {
            return self.formatted(date: .abbreviated, time: .shortened)
        }
    }
    
    /// Check if date is within the next N minutes
    func isWithinNext(minutes: Int) -> Bool {
        let interval = self.timeIntervalSinceNow
        return interval > 0 && interval < Double(minutes * 60)
    }
    
    /// Start of the day
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }
    
    /// End of the day (23:59:59)
    var endOfDay: Date {
        var components = DateComponents()
        components.day = 1
        components.second = -1
        return Calendar.current.date(byAdding: components, to: startOfDay)!
    }
}

// MARK: - TimeInterval Extensions

extension TimeInterval {
    
    /// Format as "Xh Ym" or "Ym Xs" depending on duration
    var shortFormatted: String {
        let totalSeconds = Int(self)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        } else {
            return "\(seconds)s"
        }
    }
    
    /// Format as full words
    var longFormatted: String {
        let totalSeconds = Int(self)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        
        if hours > 0 && minutes > 0 {
            return "\(hours) hour\(hours == 1 ? "" : "s"), \(minutes) minute\(minutes == 1 ? "" : "s")"
        } else if hours > 0 {
            return "\(hours) hour\(hours == 1 ? "" : "s")"
        } else if minutes > 0 {
            return "\(minutes) minute\(minutes == 1 ? "" : "s")"
        } else {
            return "Less than a minute"
        }
    }
    
    // Convenience constructors
    static func minutes(_ n: Int) -> TimeInterval {
        return TimeInterval(n * 60)
    }
    
    static func hours(_ n: Int) -> TimeInterval {
        return TimeInterval(n * 3600)
    }
    
    static func days(_ n: Int) -> TimeInterval {
        return TimeInterval(n * 86400)
    }
}

// MARK: - Calendar Extensions

extension Calendar {
    
    /// Check if a date is within the current week
    func isDateInThisWeek(_ date: Date) -> Bool {
        let now = Date()
        guard let weekStart = self.date(from: self.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)),
              let weekEnd = self.date(byAdding: .day, value: 7, to: weekStart) else {
            return false
        }
        return date >= weekStart && date < weekEnd
    }
    
    /// Get the next occurrence of a specific hour
    func nextOccurrence(ofHour hour: Int, minute: Int = 0) -> Date {
        let now = Date()
        var components = self.dateComponents([.year, .month, .day], from: now)
        components.hour = hour
        components.minute = minute
        
        var targetDate = self.date(from: components)!
        
        // If the time has passed today, move to tomorrow
        if targetDate <= now {
            targetDate = self.date(byAdding: .day, value: 1, to: targetDate)!
        }
        
        return targetDate
    }
}
