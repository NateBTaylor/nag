//
//  OnboardingWelcomeView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// First onboarding screen - introduces the Knight concept
struct OnboardingWelcomeView: View {
    let onContinue: () -> Void
    
    @State private var knightVisible = false
    @State private var textVisible = false
    @State private var buttonVisible = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(red: 0.1, green: 0.1, blue: 0.2),
                    Color(red: 0.05, green: 0.05, blue: 0.15)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            // Stars
            StarsBackground()
            
            VStack(spacing: 40) {
                Spacer()
                
                // Knight entrance
                KnightAvatarView(
                    preset: .hero,
                    mood: .vigilant,
                    customization: .default
                )
                .opacity(knightVisible ? 1 : 0)
                .scaleEffect(knightVisible ? 1 : 0.5)
                .offset(y: knightVisible ? 0 : 50)
                
                // Title and description
                VStack(spacing: 16) {
                    Text("A Knight Awaits")
                        .font(.system(size: 36, weight: .bold, design: .serif))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [.white, .yellow.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    
                    Text("Every knight needs someone to protect.\nWill you accept my sword?")
                        .font(.title3)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
                .opacity(textVisible ? 1 : 0)
                .offset(y: textVisible ? 0 : 20)
                
                Spacer()
                
                // Continue button
                Button {
                    HapticManager.shared.oathTap()
                    onContinue()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "shield.fill")
                        Text("Accept")
                            .fontWeight(.semibold)
                    }
                    .font(.title3)
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [.yellow, .orange],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 40)
                .opacity(buttonVisible ? 1 : 0)
                .offset(y: buttonVisible ? 0 : 30)
                
                // Skip option
                Button {
                    onContinue()
                } label: {
                    Text("Maybe later")
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.bottom, 40)
                .opacity(buttonVisible ? 1 : 0)
            }
        }
        .onAppear {
            animateEntrance()
        }
    }
    
    private func animateEntrance() {
        withAnimation(.spring(response: 0.8, dampingFraction: 0.7).delay(0.3)) {
            knightVisible = true
        }
        
        withAnimation(.easeOut(duration: 0.6).delay(0.8)) {
            textVisible = true
        }
        
        withAnimation(.easeOut(duration: 0.6).delay(1.2)) {
            buttonVisible = true
        }
    }
}

// MARK: - Stars Background

struct StarsBackground: View {
    @State private var stars: [(CGPoint, CGFloat, Double)] = []
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<50, id: \.self) { i in
                    if i < stars.count {
                        Circle()
                            .fill(Color.white)
                            .frame(width: stars[i].1, height: stars[i].1)
                            .position(stars[i].0)
                            .opacity(stars[i].2)
                    }
                }
            }
            .onAppear {
                generateStars(in: geo.size)
                animateStars()
            }
        }
    }
    
    private func generateStars(in size: CGSize) {
        stars = (0..<50).map { _ in
            (
                CGPoint(
                    x: CGFloat.random(in: 0...size.width),
                    y: CGFloat.random(in: 0...size.height)
                ),
                CGFloat.random(in: 1...3),
                Double.random(in: 0.2...0.8)
            )
        }
    }
    
    private func animateStars() {
        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
            stars = stars.map { star in
                (star.0, star.1, Double.random(in: 0.2...0.8))
            }
        }
    }
}

// MARK: - Preview

#Preview {
    OnboardingWelcomeView(onContinue: {})
}
