//
//  MascotCustomizationView.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import SwiftUI

struct MascotCustomizationView: View {
    @State private var settings = UserSettings.shared
    @State private var customization: KnightCustomization
    @State private var selectedTab = 0
    
    init() {
        _customization = State(initialValue: UserSettings.shared.knightCustomization)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Preview
            previewSection
            
            // Category tabs
            categoryTabs
            
            // Options
            optionsSection
        }
        .navigationTitle("Customize Knight")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: customization) { _, newValue in
            settings.knightCustomization = newValue
        }
    }
    
    // MARK: - Preview Section
    
    private var previewSection: some View {
        VStack(spacing: 16) {
            KnightAvatarView(
                preset: .hero,
                mood: .proud,
                customization: customization
            )
            .padding(.top, 20)
            
            Text(settings.knightName)
                .font(.title2.bold())
                .foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 20)
        .background(Color(.secondarySystemBackground))
    }
    
    // MARK: - Category Tabs
    
    private var categoryTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                tabButton("Helmet", icon: "shield.lefthalf.filled", index: 0)
                tabButton("Colors", icon: "paintpalette.fill", index: 1)
                tabButton("Shield", icon: "shield.fill", index: 2)
                tabButton("Cape", icon: "flag.fill", index: 3)
                tabButton("Companion", icon: "hare.fill", index: 4)
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
    }
    
    private func tabButton(_ label: String, icon: String, index: Int) -> some View {
        Button {
            HapticManager.shared.selection()
            selectedTab = index
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title3)
                Text(label)
                    .font(.caption)
            }
            .foregroundColor(selectedTab == index ? .yellow : .secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                selectedTab == index ?
                Color.yellow.opacity(0.15) : Color.clear
            )
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
    
    // MARK: - Options Section
    
    private var optionsSection: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                switch selectedTab {
                case 0:
                    helmetOptions
                case 1:
                    colorOptions
                case 2:
                    shieldOptions
                case 3:
                    capeOptions
                case 4:
                    companionOptions
                default:
                    EmptyView()
                }
            }
            .padding()
        }
    }
    
    // MARK: - Helmet Options
    
    private var helmetOptions: some View {
        ForEach(HelmetStyle.allCases) { helmet in
            optionButton(
                selected: customization.helmetStyle == helmet,
                available: KnightCustomization.isAvailable(helmet: helmet),
                requiresPro: helmet.requiresPro,
                achievement: helmet.requiredAchievement
            ) {
                VStack(spacing: 8) {
                    Image(systemName: helmet.sfSymbol)
                        .font(.title)
                    Text(helmet.displayName)
                        .font(.caption2)
                        .lineLimit(1)
                }
            } action: {
                customization.helmetStyle = helmet
            }
        }
    }
    
    // MARK: - Color Options
    
    private var colorOptions: some View {
        Group {
            Section {
                ForEach(KnightColor.allCases) { color in
                    optionButton(
                        selected: customization.primaryColor == color,
                        available: KnightCustomization.isAvailable(color: color),
                        requiresPro: color.requiresPro
                    ) {
                        VStack(spacing: 8) {
                            Circle()
                                .fill(color.color)
                                .frame(width: 40, height: 40)
                            Text(color.displayName)
                                .font(.caption2)
                        }
                    } action: {
                        customization.primaryColor = color
                    }
                }
            }
        }
    }
    
    // MARK: - Shield Options
    
    private var shieldOptions: some View {
        ForEach(ShieldEmblem.allCases) { emblem in
            optionButton(
                selected: customization.shieldEmblem == emblem,
                available: KnightCustomization.isAvailable(emblem: emblem),
                requiresPro: emblem.requiresPro
            ) {
                VStack(spacing: 8) {
                    Image(systemName: emblem.sfSymbol)
                        .font(.title)
                    Text(emblem.displayName)
                        .font(.caption2)
                }
            } action: {
                customization.shieldEmblem = emblem
            }
        }
    }
    
    // MARK: - Cape Options
    
    private var capeOptions: some View {
        ForEach(CapeStyle.allCases) { cape in
            optionButton(
                selected: customization.capeStyle == cape,
                available: KnightCustomization.isAvailable(cape: cape),
                requiresPro: cape.requiresPro
            ) {
                VStack(spacing: 8) {
                    Image(systemName: "flag.fill")
                        .font(.title)
                    Text(cape.displayName)
                        .font(.caption2)
                }
            } action: {
                customization.capeStyle = cape
            }
        }
    }
    
    // MARK: - Companion Options
    
    private var companionOptions: some View {
        Group {
            // None option
            optionButton(
                selected: customization.companion == nil,
                available: true,
                requiresPro: false
            ) {
                VStack(spacing: 8) {
                    Image(systemName: "xmark.circle")
                        .font(.title)
                    Text("None")
                        .font(.caption2)
                }
            } action: {
                customization.companion = nil
            }
            
            ForEach(Companion.allCases) { companion in
                optionButton(
                    selected: customization.companion == companion,
                    available: KnightCustomization.isAvailable(companion: companion),
                    requiresPro: companion.requiresPro,
                    achievement: companion.requiredAchievement
                ) {
                    VStack(spacing: 8) {
                        Image(systemName: companion.sfSymbol)
                            .font(.title)
                        Text(companion.displayName)
                            .font(.caption2)
                            .lineLimit(1)
                    }
                } action: {
                    customization.companion = companion
                }
            }
        }
    }
    
    // MARK: - Option Button
    
    private func optionButton<Content: View>(
        selected: Bool,
        available: Bool,
        requiresPro: Bool,
        achievement: Achievement? = nil,
        @ViewBuilder content: () -> Content,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            if available {
                HapticManager.shared.selection()
                action()
            } else {
                HapticManager.shared.error()
            }
        } label: {
            VStack {
                content()
                    .foregroundColor(available ? (selected ? .yellow : .primary) : .gray)
                
                // Lock indicator
                if !available {
                    HStack(spacing: 2) {
                        if requiresPro {
                            Image(systemName: "crown.fill")
                                .font(.caption2)
                                .foregroundColor(.yellow)
                        } else if achievement != nil {
                            Image(systemName: "trophy.fill")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(selected ? Color.yellow.opacity(0.2) : Color(.secondarySystemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(selected ? Color.yellow : Color.clear, lineWidth: 2)
                    )
            )
            .opacity(available ? 1 : 0.5)
        }
        .disabled(!available)
    }
}

#Preview {
    NavigationStack {
        MascotCustomizationView()
    }
}
