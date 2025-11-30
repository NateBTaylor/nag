//
//  NightModeView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// Night mode / quiet hours configuration view
struct NightModeView: View {
    @State private var settings = UserSettings.shared
    
    var body: some View {
        Form {
            Section {
                Toggle("Enable Quiet Hours", isOn: Binding(
                    get: { settings.quietHoursEnabled },
                    set: { settings.quietHoursEnabled = $0 }
                ))
            }
            
            if settings.quietHoursEnabled {
                Section {
                    Picker("Start Time", selection: Binding(
                        get: { settings.quietHoursStart },
                        set: { settings.quietHoursStart = $0 }
                    )) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(formatHour(hour)).tag(hour)
                        }
                    }
                    
                    Picker("End Time", selection: Binding(
                        get: { settings.quietHoursEnd },
                        set: { settings.quietHoursEnd = $0 }
                    )) {
                        ForEach(0..<24, id: \.self) { hour in
                            Text(formatHour(hour)).tag(hour)
                        }
                    }
                } header: {
                    Text("Schedule")
                } footer: {
                    Text("Normal and Gentle reminders will be silenced. Urgent and Nuclear reminders will still notify you.")
                }
            }
        }
        .navigationTitle("Quiet Hours")
    }
    
    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationStack {
        NightModeView()
    }
}
