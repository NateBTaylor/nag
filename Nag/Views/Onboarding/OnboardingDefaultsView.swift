//
//  OnboardingDefaultsView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// Final onboarding screen - set default preferences and create first reminder
struct OnboardingDefaultsView: View {
    let onComplete: () -> Void
    
    @Environment(UserSettings.self) private var settings
    @Environment(MascotManager.self) private var mascotManager
    
    @State private var selectedLevel = 1
    @State private var selectedUseCase: UseCase = .general
    @State private var userName = ""
    @State private var showCompletion = false
    
    enum UseCase: String, CaseIterable {
        case adhd = "ADHD/Focus Support"
        case medication = "Medication Reminders"
        case work = "Work Deadlines"
        case personal = "Personal Tasks"
        case general = "General Use"
        
        var description: String {
            switch self {
            case .adhd: return "I need persistent reminders that won't let me forget"
            case .medication: return "Critical timing for health-related tasks"
            case .work: return "Professional deadlines and meetings"
            case .personal: return "Everyday life tasks and errands"
            case .general: return "A mix of everything"
            }
        }
        
        var suggestedLevel: Int {
            switch self {
            case .adhd: return 2
            case .medication: return 3
            case .work: return 2
            case .personal: return 1
            case .general: return 1
            }
        }
        
        var icon: String {
            switch self {
            case .adhd: return "brain.head.profile"
            case .medication: return "pill.fill"
            case .work: return "briefcase.fill"
            case .personal: return "house.fill"
            case .general: return "star.fill"
            }
        }
    }
    
    var body: some View {
        ZStack {
            // Background
            Color(red: 0.08, green: 0.08, blue: 0.15)
                .ignoresSafeArea()
            
            if !showCompletion {
                ScrollView {
                    VStack(spacing: 30) {
                        // Header
                        VStack(spacing: 12) {
                            KnightAvatarView(
                                preset: .medium,
                                mood: .vigilant,
                                customization: .default
                            )
                            
                            Text("Final Preparations")
                                .font(.system(size: 28, weight: .bold, design: .serif))
                                .foregroundColor(.yellow)
                            
                            Text("Let's customize \(settings.knightName)'s approach")
                                .font(.body)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(.top, 40)
                        
                        // Your name (optional)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("What should \(settings.knightName) call you?")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                            
                            TextField("Your name (optional)", text: $userName)
                                .font(.body)
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.white.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .padding(.horizontal, 20)
                        
                        // Use case selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("What will you use Nag for?")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            ForEach(UseCase.allCases, id: \.self) { useCase in
                                useCaseButton(useCase)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // Default nag level
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Default Persistence Level")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            // Level display
                            HStack {
                                Text(levelEmoji)
                                    .font(.system(size: 50))
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(levelName)
                                        .font(.title3.bold())
                                        .foregroundColor(levelColor)
                                    Text(levelDescription)
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.6))
                                }
                                
                                Spacer()
                            }
                            .padding()
                            .background(levelColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            
                            // Slider
                            HStack {
                                Text("🔔")
                                Slider(
                                    value: Binding(
                                        get: { Double(selectedLevel) },
                                        set: {
                                            selectedLevel = Int($0)
                                            HapticManager.shared.nagLevelChange()
                                        }
                                    ),
                                    in: 0...4,
                                    step: 1
                                )
                                .tint(levelColor)
                                Text("☢️")
                            }
                            .padding(.horizontal)
                            
                            Text("You can adjust this per reminder")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.5))
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                        .padding(.horizontal, 20)
                        
                        Spacer(minLength: 30)
                        
                        // Complete button
                        Button {
                            completeSetup()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "flag.checkered")
                                Text("Begin Your Quest")
                            }
                            .font(.headline)
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.yellow)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .padding(.horizontal, 40)
                        .padding(.bottom, 40)
                    }
                }
            }
            
            // Completion overlay
            if showCompletion {
                completionOverlay
            }
        }
    }
    
    // MARK: - Use Case Button
    
    private func useCaseButton(_ useCase: UseCase) -> some View {
        Button {
            HapticManager.shared.selection()
            selectedUseCase = useCase
            selectedLevel = useCase.suggestedLevel
        } label: {
            HStack(spacing: 12) {
                Image(systemName: useCase.icon)
                    .font(.title3)
                    .foregroundColor(selectedUseCase == useCase ? .black : .yellow)
                    .frame(width: 30)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(useCase.rawValue)
                        .font(.subheadline.bold())
                        .foregroundColor(selectedUseCase == useCase ? .black : .white)
                    Text(useCase.description)
                        .font(.caption)
                        .foregroundColor(selectedUseCase == useCase ? .black.opacity(0.7) : .white.opacity(0.5))
                }
                
                Spacer()
                
                if selectedUseCase == useCase {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.black)
                }
            }
            .padding()
            .background(
                selectedUseCase == useCase ?
                Color.yellow : Color.white.opacity(0.05)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    // MARK: - Level Display
    
    private var levelEmoji: String {
        switch selectedLevel {
        case 0: return "🔔"
        case 1: return "😊"
        case 2: return "😤"
        case 3: return "📞"
        case 4: return "☢️"
        default: return "🔔"
        }
    }
    
    private var levelName: String {
        switch selectedLevel {
        case 0: return "Normal"
        case 1: return "Gentle"
        case 2: return "Persistent"
        case 3: return "Urgent"
        case 4: return "Nuclear"
        default: return "Normal"
        }
    }
    
    private var levelDescription: String {
        switch selectedLevel {
        case 0: return "Single notification"
        case 1: return "Repeated reminders"
        case 2: return "Increasing intensity"
        case 3: return "Won't stop until you respond"
        case 4: return "Texts your buddy if ignored"
        default: return ""
        }
    }
    
    private var levelColor: Color {
        switch selectedLevel {
        case 0: return .blue
        case 1: return .green
        case 2: return .yellow
        case 3: return .orange
        case 4: return .red
        default: return .blue
        }
    }
    
    // MARK: - Completion Overlay
    
    private var completionOverlay: some View {
        ZStack {
            Color.black.opacity(0.9)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                KnightAvatarView(
                    preset: .hero,
                    mood: .proud,
                    customization: .default
                )
                
                VStack(spacing: 12) {
                    Text("Setup Complete!")
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundColor(.yellow)
                    
                    Text("\(settings.knightName) is ready to guard your tasks")
                        .font(.body)
                        .foregroundColor(.white.opacity(0.8))
                }
                
                // First achievement!
                HStack(spacing: 8) {
                    Image(systemName: "gift.fill")
                        .foregroundColor(.purple)
                    Text("Achievement Ready: Complete your first reminder!")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding()
                .background(Color.purple.opacity(0.2))
                .clipShape(Capsule())
                
                // Continue button - user taps to proceed
                Button {
                    HapticManager.shared.success()
                    onComplete()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.right.circle.fill")
                        Text("Start Using Nag")
                    }
                    .font(.headline)
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.yellow)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 40)
                .padding(.top, 20)
            }
        }
        .transition(.opacity)
        .onAppear {
            HapticManager.shared.celebration()
        }
    }
    
    // MARK: - Actions
    
    private func completeSetup() {
        // Save settings
        settings.defaultNagLevel = selectedLevel
        settings.userName = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        HapticManager.shared.celebration()
        
        withAnimation(.easeOut(duration: 0.3)) {
            showCompletion = true
        }
    }
}

// MARK: - Preview

#Preview {
    OnboardingDefaultsView(onComplete: {})
        .environment(UserSettings.shared)
        .environment(MascotManager.shared)
}
