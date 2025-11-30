//
//  KnightOverlayView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// Full-screen Knight overlay for celebrations, achievements, and special moments
struct KnightOverlayView: View {
    let type: OverlayType
    let customization: KnightCustomization
    let onDismiss: () -> Void
    
    @State private var isVisible = false
    @State private var scale: CGFloat = 0.5
    @State private var particlesVisible = false
    
    enum OverlayType {
        case celebration(message: String)
        case achievement(Achievement)
        case streakMilestone(count: Int)
        case levelUp(newLevel: Int)
        case oathComplete(knightName: String)
        
        var title: String {
            switch self {
            case .celebration: return "Quest Complete!"
            case .achievement(let a): return a.title
            case .streakMilestone(let count): return "\(count) Day Streak!"
            case .levelUp(let level): return "Level \(level)!"
            case .oathComplete: return "The Oath is Sealed"
            }
        }
        
        var mood: MascotManager.KnightMood {
            switch self {
            case .celebration: return .relieved
            case .achievement: return .celebrating
            case .streakMilestone: return .proud
            case .levelUp: return .proud
            case .oathComplete: return .vigilant
            }
        }
    }
    
    var body: some View {
        ZStack {
            // Dimmed background
            Color.black.opacity(isVisible ? 0.7 : 0)
                .ignoresSafeArea()
                .onTapGesture {
                    dismiss()
                }
            
            // Particle effects
            if particlesVisible {
                particleLayer
            }
            
            // Main content
            VStack(spacing: 24) {
                // Knight
                KnightAvatarView(
                    preset: .hero,
                    mood: type.mood,
                    customization: customization
                )
                .scaleEffect(scale)
                
                // Title
                Text(type.title)
                    .font(.system(size: 32, weight: .bold, design: .serif))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.yellow, .orange],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .opacity(isVisible ? 1 : 0)
                
                // Subtitle/Message
                subtitleView
                    .opacity(isVisible ? 1 : 0)
                
                // Reward badge (if achievement)
                if case .achievement(let achievement) = type,
                   let reward = achievement.reward {
                    rewardBadge(reward: reward)
                        .opacity(isVisible ? 1 : 0)
                }
                
                // Dismiss button
                Button {
                    dismiss()
                } label: {
                    Text("Continue")
                        .font(.headline)
                        .foregroundColor(.black)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 12)
                        .background(Color.yellow)
                        .clipShape(Capsule())
                }
                .opacity(isVisible ? 1 : 0)
                .padding(.top, 20)
            }
            .padding(40)
        }
        .onAppear {
            animate()
        }
    }
    
    // MARK: - Subtitle
    
    @ViewBuilder
    private var subtitleView: some View {
        switch type {
        case .celebration(let message):
            Text(message)
                .font(.title3)
                .foregroundColor(.white.opacity(0.9))
                .multilineTextAlignment(.center)
            
        case .achievement(let achievement):
            VStack(spacing: 8) {
                Image(systemName: achievement.icon)
                    .font(.system(size: 40))
                    .foregroundColor(.yellow)
                
                Text(achievement.description)
                    .font(.body)
                    .foregroundColor(.white.opacity(0.8))
                    .multilineTextAlignment(.center)
            }
            
        case .streakMilestone(let count):
            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(0..<min(count/7, 5), id: \.self) { _ in
                        Image(systemName: "flame.fill")
                            .foregroundColor(.orange)
                    }
                }
                .font(.title2)
                
                Text("Your dedication is legendary!")
                    .font(.body)
                    .foregroundColor(.white.opacity(0.8))
            }
            
        case .levelUp(let level):
            Text("Relationship Level \(level)")
                .font(.title3)
                .foregroundColor(.white.opacity(0.9))
            
        case .oathComplete(let knightName):
            VStack(spacing: 12) {
                Text("Your loyal guardian")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                
                Text(knightName)
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundColor(.yellow)
                
                Text("stands ready to serve")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
    }
    
    // MARK: - Reward Badge
    
    private func rewardBadge(reward: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "gift.fill")
                .foregroundColor(.purple)
            Text("Unlocked: \(reward)")
                .font(.subheadline.bold())
                .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.purple.opacity(0.3))
        .clipShape(Capsule())
    }
    
    // MARK: - Particles
    
    private var particleLayer: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(0..<30, id: \.self) { i in
                    particleView(index: i, size: geo.size)
                }
            }
        }
    }
    
    private func particleView(index: Int, size: CGSize) -> some View {
        let randomX = CGFloat.random(in: 0...size.width)
        let randomDelay = Double.random(in: 0...0.5)
        let particleSize = CGFloat.random(in: 4...12)
        
        let colors: [Color] = [.yellow, .orange, .white, customization.secondaryColor.color]
        
        return Circle()
            .fill(colors[index % colors.count])
            .frame(width: particleSize, height: particleSize)
            .position(x: randomX, y: size.height + 20)
            .modifier(ParticleRiseModifier(
                isActive: particlesVisible,
                delay: randomDelay,
                finalY: -50
            ))
    }
    
    // MARK: - Animation
    
    private func animate() {
        HapticManager.shared.achievementUnlock()
        
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            isVisible = true
            scale = 1.0
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            particlesVisible = true
        }
    }
    
    private func dismiss() {
        HapticManager.shared.mediumTap()
        
        withAnimation(.easeOut(duration: 0.3)) {
            isVisible = false
            scale = 0.8
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            onDismiss()
        }
    }
}

// MARK: - Particle Animation Modifier

struct ParticleRiseModifier: ViewModifier {
    let isActive: Bool
    let delay: Double
    let finalY: CGFloat
    
    @State private var yOffset: CGFloat = 0
    @State private var opacity: Double = 0
    @State private var rotation: Double = 0
    
    func body(content: Content) -> some View {
        content
            .offset(y: yOffset)
            .opacity(opacity)
            .rotationEffect(.degrees(rotation))
            .onAppear {
                guard isActive else { return }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    withAnimation(.easeOut(duration: 2.0)) {
                        yOffset = finalY - CGFloat.random(in: 200...400)
                        opacity = 0
                        rotation = Double.random(in: -180...180)
                    }
                    
                    // Fade in first
                    withAnimation(.easeIn(duration: 0.2)) {
                        opacity = 1
                    }
                }
            }
    }
}

// MARK: - Convenience Modifiers

extension View {
    func knightCelebration(
        isPresented: Binding<Bool>,
        type: KnightOverlayView.OverlayType,
        customization: KnightCustomization = .default
    ) -> some View {
        self.overlay {
            if isPresented.wrappedValue {
                KnightOverlayView(
                    type: type,
                    customization: customization,
                    onDismiss: { isPresented.wrappedValue = false }
                )
            }
        }
    }
}

// MARK: - Preview

#Preview("Celebration") {
    Color.gray
        .ignoresSafeArea()
        .overlay {
            KnightOverlayView(
                type: .celebration(message: "You completed 'Call Mom'!"),
                customization: .default,
                onDismiss: {}
            )
        }
}

#Preview("Achievement") {
    Color.gray
        .ignoresSafeArea()
        .overlay {
            KnightOverlayView(
                type: .achievement(.weekWarrior),
                customization: .default,
                onDismiss: {}
            )
        }
}

#Preview("Oath Complete") {
    Color.gray
        .ignoresSafeArea()
        .overlay {
            KnightOverlayView(
                type: .oathComplete(knightName: "Sir Persists-a-Lot"),
                customization: .default,
                onDismiss: {}
            )
        }
}
