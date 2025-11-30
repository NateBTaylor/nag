//
//  OnboardingOathView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// The Oath ceremony - user commits to their Knight, names them
struct OnboardingOathView: View {
    let onContinue: () -> Void
    
    @Environment(UserSettings.self) private var settings
    @State private var currentLine = 0
    @State private var knightName = ""
    @State private var showNameField = false
    @State private var oathComplete = false
    @State private var knightBowing = false
    
    private let oathLines = [
        "I shall not ignore what matters.",
        "I shall face my tasks with courage.",
        "I shall accept help when I falter.",
        "My Knight shall guard my duties."
    ]
    
    private let suggestedNames = [
        "Sir Nags-a-Lot",
        "Sir Persists",
        "Sir Steadfast",
        "Lady Reminder",
        "Sir Vigilant",
        "Knight Keeper",
        "Sir Dutiful",
        "Guardian Knight"
    ]
    
    var body: some View {
        ZStack {
            // Background
            Color(red: 0.08, green: 0.08, blue: 0.15)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Knight (kneeling initially, then rising)
                KnightAvatarView(
                    preset: .large,
                    mood: oathComplete ? .proud : .vigilant,
                    customization: .default
                )
                .rotationEffect(.degrees(knightBowing ? 15 : 0))
                .offset(y: knightBowing ? 20 : 0)
                
                if !showNameField {
                    // Oath section
                    VStack(spacing: 20) {
                        Text("The Oath")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(.yellow)
                        
                        // Oath lines
                        VStack(spacing: 16) {
                            ForEach(0..<oathLines.count, id: \.self) { index in
                                oathLineView(index: index)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    
                    Spacer()
                    
                    // Tap to continue indicator
                    if currentLine < oathLines.count {
                        Text("Tap each line to speak")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.5))
                    } else {
                        Button {
                            HapticManager.shared.oathTap()
                            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                                showNameField = true
                                knightBowing = true
                            }
                        } label: {
                            Text("Continue")
                                .font(.headline)
                                .foregroundColor(.black)
                                .padding(.horizontal, 50)
                                .padding(.vertical, 14)
                                .background(Color.yellow)
                                .clipShape(Capsule())
                        }
                    }
                } else {
                    // Naming section
                    VStack(spacing: 24) {
                        Text("Name Your Knight")
                            .font(.system(size: 24, weight: .bold, design: .serif))
                            .foregroundColor(.yellow)
                        
                        Text("What shall I be called, my liege?")
                            .font(.body)
                            .foregroundColor(.white.opacity(0.7))
                            .italic()
                        
                        // Name input
                        TextField("Enter a name...", text: $knightName)
                            .font(.title2)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .padding(.horizontal, 40)
                        
                        // Suggestions
                        Text("Or choose:")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.5))
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 10) {
                            ForEach(suggestedNames, id: \.self) { name in
                                Button {
                                    HapticManager.shared.selection()
                                    knightName = name
                                } label: {
                                    Text(name)
                                        .font(.subheadline)
                                        .foregroundColor(knightName == name ? .black : .white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .frame(maxWidth: .infinity)
                                        .background(
                                            knightName == name ?
                                            Color.yellow : Color.white.opacity(0.1)
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        Spacer()
                        
                        // Confirm button
                        Button {
                            confirmName()
                        } label: {
                            Text("Confirm")
                                .font(.headline)
                                .foregroundColor(.black)
                                .padding(.horizontal, 50)
                                .padding(.vertical, 14)
                                .background(
                                    knightName.isEmpty ?
                                    Color.gray : Color.yellow
                                )
                                .clipShape(Capsule())
                        }
                        .disabled(knightName.isEmpty)
                    }
                    
                    Spacer()
                }
                
                Spacer()
            }
            .padding(.vertical, 40)
            
            // Oath complete overlay
            if oathComplete {
                oathCompleteOverlay
            }
        }
    }
    
    // MARK: - Oath Line View
    
    private func oathLineView(index: Int) -> some View {
        let isSpoken = index < currentLine
        let isCurrent = index == currentLine
        
        return Button {
            if isCurrent {
                speakLine()
            }
        } label: {
            HStack {
                if isSpoken {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                } else {
                    Image(systemName: isCurrent ? "circle" : "circle")
                        .foregroundColor(isCurrent ? .yellow : .gray)
                }
                
                Text(oathLines[index])
                    .font(.system(size: 18, design: .serif))
                    .foregroundColor(isSpoken ? .white : (isCurrent ? .yellow : .gray))
                    .italic(isCurrent)
                
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isCurrent ? Color.yellow.opacity(0.15) : Color.clear)
            )
        }
        .disabled(!isCurrent)
    }
    
    // MARK: - Oath Complete Overlay
    
    private var oathCompleteOverlay: some View {
        ZStack {
            Color.black.opacity(0.8)
                .ignoresSafeArea()
            
            VStack(spacing: 30) {
                KnightAvatarView(
                    preset: .hero,
                    mood: .proud,
                    customization: .default
                )
                
                VStack(spacing: 12) {
                    Text("I am \(knightName)")
                        .font(.system(size: 32, weight: .bold, design: .serif))
                        .foregroundColor(.yellow)
                    
                    Text("and I am yours.")
                        .font(.system(size: 24, design: .serif))
                        .foregroundColor(.white)
                        .italic()
                }
                
                Button {
                    HapticManager.shared.celebration()
                    onContinue()
                } label: {
                    Text("Begin Our Quest")
                        .font(.headline)
                        .foregroundColor(.black)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 14)
                        .background(Color.yellow)
                        .clipShape(Capsule())
                }
                .padding(.top, 20)
            }
        }
        .transition(.opacity)
    }
    
    // MARK: - Actions
    
    private func speakLine() {
        HapticManager.shared.oathTap()
        
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            currentLine += 1
        }
    }
    
    private func confirmName() {
        let finalName = knightName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !finalName.isEmpty else { return }
        
        settings.knightName = finalName
        
        HapticManager.shared.celebration()
        
        withAnimation(.easeOut(duration: 0.5)) {
            knightBowing = false
            oathComplete = true
        }
    }
}

// MARK: - Preview

#Preview {
    OnboardingOathView(onContinue: {})
        .environment(UserSettings.shared)
}
