//
//  KnightAvatarView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

/// The visual representation of the Knight mascot
struct KnightAvatarView: View {
    let size: CGFloat
    let mood: MascotManager.KnightMood
    let customization: KnightCustomization
    var animated: Bool = true
    var showGlow: Bool = true
    
    @State private var isAnimating = false
    @State private var bounceOffset: CGFloat = 0
    @State private var glowOpacity: Double = 0.5
    
    var body: some View {
        ZStack {
            // Glow effect based on mood
            if showGlow {
                Circle()
                    .fill(mood.color.opacity(glowOpacity * 0.3))
                    .frame(width: size * 1.4, height: size * 1.4)
                    .blur(radius: size * 0.2)
            }
            
            // Knight body
            knightBody
                .offset(y: bounceOffset)
        }
        .onAppear {
            if animated {
                startAnimations()
            }
        }
        .onChange(of: mood) { _, newMood in
            if animated {
                reactToMoodChange(newMood)
            }
        }
    }
    
    // MARK: - Knight Body
    
    private var knightBody: some View {
        ZStack {
            // Shield (behind body)
            shieldView
                .offset(x: -size * 0.15, y: size * 0.05)
            
            // Body/Armor
            armorView
            
            // Helmet
            helmetView
                .offset(y: -size * 0.25)
            
            // Weapon (if any mood-specific)
            weaponView
                .offset(x: size * 0.2)
            
            // Companion (if unlocked)
            if let companion = customization.companion {
                companionView(companion)
                    .offset(x: size * 0.35, y: size * 0.2)
            }
            
            // Mood-specific overlay (e.g., sweat drops, hearts, etc.)
            moodOverlay
        }
        .frame(width: size, height: size)
    }
    
    // MARK: - Components
    
    private var helmetView: some View {
        ZStack {
            // Helmet base
            Image(systemName: "shield.lefthalf.filled")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size * 0.5, height: size * 0.5)
                .foregroundStyle(customization.primaryColor.color)
                .rotationEffect(.degrees(180))
            
            // Visor slit (eyes area)
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.black.opacity(0.8))
                .frame(width: size * 0.25, height: size * 0.04)
                .offset(y: size * 0.02)
            
            // Eye dots based on mood
            HStack(spacing: size * 0.08) {
                Circle()
                    .fill(eyeColor)
                    .frame(width: size * 0.04, height: size * 0.04)
                Circle()
                    .fill(eyeColor)
                    .frame(width: size * 0.04, height: size * 0.04)
            }
            .offset(y: size * 0.02)
            
            // Plume/crest
            plumeView
                .offset(y: -size * 0.22)
        }
    }
    
    private var plumeView: some View {
        Image(systemName: "flame.fill")
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size * 0.15, height: size * 0.2)
            .foregroundStyle(customization.secondaryColor.color)
            .rotationEffect(.degrees(isAnimating && mood == .alert ? 10 : 0))
            .animation(
                mood == .alert ?
                    .easeInOut(duration: 0.3).repeatForever(autoreverses: true) :
                    .default,
                value: isAnimating
            )
    }
    
    private var armorView: some View {
        ZStack {
            // Chest plate
            RoundedRectangle(cornerRadius: size * 0.08)
                .fill(customization.primaryColor.color)
                .frame(width: size * 0.45, height: size * 0.35)
            
            // Shoulder guards
            HStack(spacing: size * 0.35) {
                RoundedRectangle(cornerRadius: size * 0.04)
                    .fill(customization.primaryColor.color)
                    .frame(width: size * 0.12, height: size * 0.1)
                    .rotationEffect(.degrees(-15))
                
                RoundedRectangle(cornerRadius: size * 0.04)
                    .fill(customization.primaryColor.color)
                    .frame(width: size * 0.12, height: size * 0.1)
                    .rotationEffect(.degrees(15))
            }
            .offset(y: -size * 0.12)
            
            // Belt
            RoundedRectangle(cornerRadius: size * 0.02)
                .fill(customization.secondaryColor.color)
                .frame(width: size * 0.4, height: size * 0.04)
                .offset(y: size * 0.12)
        }
    }
    
    private var shieldView: some View {
        ZStack {
            // Shield shape
            Image(systemName: "shield.fill")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size * 0.35, height: size * 0.4)
                .foregroundStyle(customization.secondaryColor.color)
            
            // Emblem
            Image(systemName: customization.shieldEmblem.sfSymbol)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size * 0.12, height: size * 0.12)
                .foregroundStyle(customization.primaryColor.color)
        }
    }
    
    private var weaponView: some View {
        Group {
            switch mood {
            case .alert, .distressed:
                // Sword raised
                Image(systemName: "arrow.up")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size * 0.08, height: size * 0.35)
                    .foregroundStyle(Color.gray)
                    .rotationEffect(.degrees(-30))
                
            case .relieved, .celebrating:
                // Sword lowered in salute
                Image(systemName: "arrow.up")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size * 0.06, height: size * 0.25)
                    .foregroundStyle(Color.gray)
                    .rotationEffect(.degrees(45))
                    .offset(y: size * 0.1)
                
            default:
                // Sword at rest
                Image(systemName: "arrow.up")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: size * 0.06, height: size * 0.25)
                    .foregroundStyle(Color.gray)
                    .rotationEffect(.degrees(15))
                    .offset(y: size * 0.05)
            }
        }
    }
    
    private func companionView(_ companion: Companion) -> some View {
        Image(systemName: companion.sfSymbol)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size * 0.15, height: size * 0.15)
            .foregroundStyle(customization.secondaryColor.color)
    }
    
    @ViewBuilder
    private var moodOverlay: some View {
        switch mood {
        case .distressed:
            // Sweat drops
            HStack(spacing: size * 0.02) {
                droplet
                    .offset(x: size * 0.15, y: -size * 0.1)
                droplet
                    .offset(x: size * 0.18, y: -size * 0.05)
                    .opacity(0.7)
            }
            
        case .relieved, .celebrating:
            // Sparkles
            Image(systemName: "sparkles")
                .foregroundStyle(Color.yellow)
                .font(.system(size: size * 0.15))
                .offset(x: size * 0.25, y: -size * 0.35)
            
        case .proud:
            // Stars
            Image(systemName: "star.fill")
                .foregroundStyle(Color.yellow)
                .font(.system(size: size * 0.1))
                .offset(x: -size * 0.28, y: -size * 0.35)
            
        case .disappointed:
            // Cloud
            Image(systemName: "cloud.fill")
                .foregroundStyle(Color.gray.opacity(0.5))
                .font(.system(size: size * 0.12))
                .offset(y: -size * 0.4)
            
        default:
            EmptyView()
        }
    }
    
    private var droplet: some View {
        Circle()
            .fill(Color.blue.opacity(0.6))
            .frame(width: size * 0.04, height: size * 0.06)
    }
    
    // MARK: - Computed Properties
    
    private var eyeColor: Color {
        switch mood {
        case .distressed: return .red
        case .alert: return .orange
        case .relieved, .celebrating, .proud: return .green
        case .disappointed: return .gray
        default: return .white
        }
    }
    
    // MARK: - Animations
    
    private func startAnimations() {
        isAnimating = true
        
        // Gentle idle bounce
        withAnimation(
            .easeInOut(duration: 2)
            .repeatForever(autoreverses: true)
        ) {
            bounceOffset = -3
        }
        
        // Glow pulse
        withAnimation(
            .easeInOut(duration: 1.5)
            .repeatForever(autoreverses: true)
        ) {
            glowOpacity = 0.8
        }
    }
    
    private func reactToMoodChange(_ newMood: MascotManager.KnightMood) {
        switch newMood {
        case .alert, .distressed:
            // Quick shake
            withAnimation(.easeInOut(duration: 0.1).repeatCount(3, autoreverses: true)) {
                bounceOffset = 5
            }
            
        case .relieved, .celebrating:
            // Jump!
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                bounceOffset = -15
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    bounceOffset = 0
                }
            }
            
        case .disappointed:
            // Slump
            withAnimation(.easeOut(duration: 0.5)) {
                bounceOffset = 5
            }
            
        default:
            break
        }
    }
}

// MARK: - Size Presets

extension KnightAvatarView {
    enum SizePreset {
        case tiny      // Notification, badge
        case small     // List row
        case medium    // Card, header
        case large     // Detail view
        case hero      // Onboarding, celebration
        
        var size: CGFloat {
            switch self {
            case .tiny: return 32
            case .small: return 48
            case .medium: return 80
            case .large: return 120
            case .hero: return 200
            }
        }
    }
    
    init(preset: SizePreset, mood: MascotManager.KnightMood, customization: KnightCustomization = .default) {
        self.size = preset.size
        self.mood = mood
        self.customization = customization
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 30) {
        HStack(spacing: 20) {
            ForEach(MascotManager.KnightMood.allCases, id: \.self) { mood in
                VStack {
                    KnightAvatarView(
                        size: 60,
                        mood: mood,
                        customization: .default
                    )
                    Text(mood.rawValue)
                        .font(.caption2)
                }
            }
        }
        
        KnightAvatarView(
            preset: .hero,
            mood: .vigilant,
            customization: KnightCustomization(
                helmetStyle: .classic,
                primaryColor: .crimson,
                secondaryColor: .gold,
                shieldEmblem: .dragon,
                capeStyle: .flowing,
                companion: .falcon
            )
        )
    }
    .padding()
    .background(Color.black)
}
