//
//  KnightCustomization.swift
//  Nag
//
//  Created by Nate Taylor on 11/28/25.
//

import Foundation
import SwiftUI

/// Defines the visual appearance of the user's Knight mascot
struct KnightCustomization: Codable, Equatable {
    var helmetStyle: HelmetStyle
    var primaryColor: KnightColor
    var secondaryColor: KnightColor
    var shieldEmblem: ShieldEmblem
    var capeStyle: CapeStyle
    var companion: Companion?
    
    static let `default` = KnightCustomization(
        helmetStyle: .classic,
        primaryColor: .steel,
        secondaryColor: .gold,
        shieldEmblem: .bell,
        capeStyle: .standard,
        companion: nil
    )
}

// MARK: - Helmet Styles

enum HelmetStyle: String, Codable, CaseIterable, Identifiable {
    case classic = "classic"
    case viking = "viking"
    case samurai = "samurai"
    case roman = "roman"
    case spartan = "spartan"
    case crusader = "crusader"
    case barbute = "barbute"
    case greatHelm = "great_helm"
    case sallet = "sallet"
    case morion = "morion"
    case kabuto = "kabuto"
    case crown = "crown"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .classic: return "Classic Knight"
        case .viking: return "Viking Helm"
        case .samurai: return "Samurai Kabuto"
        case .roman: return "Roman Galea"
        case .spartan: return "Spartan Corinthian"
        case .crusader: return "Crusader's Helm"
        case .barbute: return "Italian Barbute"
        case .greatHelm: return "Great Helm"
        case .sallet: return "Gothic Sallet"
        case .morion: return "Spanish Morion"
        case .kabuto: return "Japanese Kabuto"
        case .crown: return "Royal Crown"
        }
    }
    
    var sfSymbol: String {
        // Map to closest SF Symbol for placeholder, real app would use custom assets
        switch self {
        case .classic, .crusader, .greatHelm, .barbute, .sallet:
            return "helmet"
        case .viking:
            return "shield.lefthalf.filled"
        case .samurai, .kabuto:
            return "theatermasks"
        case .roman, .spartan, .morion:
            return "crown"
        case .crown:
            return "crown.fill"
        }
    }
    
    var requiresPro: Bool {
        switch self {
        case .classic, .crusader, .roman:
            return false
        default:
            return true
        }
    }
    
    /// Achievement required to unlock (if any)
    var requiredAchievement: Achievement? {
        switch self {
        case .crown: return .perfectWeek
        case .viking: return .weekWarrior
        case .spartan: return .centurion
        default: return nil
        }
    }
}

// MARK: - Knight Colors

enum KnightColor: String, Codable, CaseIterable, Identifiable {
    case steel = "steel"
    case gold = "gold"
    case silver = "silver"
    case bronze = "bronze"
    case crimson = "crimson"
    case navy = "navy"
    case emerald = "emerald"
    case purple = "purple"
    case black = "black"
    case white = "white"
    case rose = "rose"
    case sunset = "sunset"
    case ocean = "ocean"
    case forest = "forest"
    case midnight = "midnight"
    case flame = "flame"
    case ice = "ice"
    case shadow = "shadow"
    case aurora = "aurora"
    case rainbow = "rainbow"
    
    var id: String { rawValue }
    
    var displayName: String {
        rawValue.capitalized
    }
    
    var color: Color {
        switch self {
        case .steel: return Color(red: 0.44, green: 0.50, blue: 0.56)
        case .gold: return Color(red: 0.83, green: 0.69, blue: 0.22)
        case .silver: return Color(red: 0.75, green: 0.75, blue: 0.75)
        case .bronze: return Color(red: 0.80, green: 0.50, blue: 0.20)
        case .crimson: return Color(red: 0.86, green: 0.08, blue: 0.24)
        case .navy: return Color(red: 0.0, green: 0.13, blue: 0.40)
        case .emerald: return Color(red: 0.31, green: 0.78, blue: 0.47)
        case .purple: return Color(red: 0.50, green: 0.0, blue: 0.50)
        case .black: return Color(red: 0.10, green: 0.10, blue: 0.10)
        case .white: return Color(red: 0.95, green: 0.95, blue: 0.95)
        case .rose: return Color(red: 1.0, green: 0.41, blue: 0.71)
        case .sunset: return Color(red: 0.98, green: 0.45, blue: 0.02)
        case .ocean: return Color(red: 0.0, green: 0.47, blue: 0.75)
        case .forest: return Color(red: 0.13, green: 0.37, blue: 0.31)
        case .midnight: return Color(red: 0.10, green: 0.10, blue: 0.44)
        case .flame: return Color(red: 0.89, green: 0.26, blue: 0.20)
        case .ice: return Color(red: 0.53, green: 0.81, blue: 0.92)
        case .shadow: return Color(red: 0.18, green: 0.18, blue: 0.22)
        case .aurora: return Color(red: 0.49, green: 0.78, blue: 0.76)
        case .rainbow: return Color(red: 0.58, green: 0.44, blue: 0.86) // Placeholder
        }
    }
    
    var requiresPro: Bool {
        switch self {
        case .steel, .gold, .silver, .crimson, .navy:
            return false
        default:
            return true
        }
    }
}

// MARK: - Shield Emblems

enum ShieldEmblem: String, Codable, CaseIterable, Identifiable {
    case bell = "bell"
    case sword = "sword"
    case lion = "lion"
    case eagle = "eagle"
    case dragon = "dragon"
    case crown = "crown"
    case star = "star"
    case heart = "heart"
    case flame = "flame"
    case moon = "moon"
    case sun = "sun"
    case tree = "tree"
    case wolf = "wolf"
    case horse = "horse"
    case custom = "custom"
    
    var id: String { rawValue }
    
    var displayName: String {
        rawValue.capitalized
    }
    
    var sfSymbol: String {
        switch self {
        case .bell: return "bell.fill"
        case .sword: return "arrow.up.heart.fill"
        case .lion: return "pawprint.fill"
        case .eagle: return "bird.fill"
        case .dragon: return "flame.fill"
        case .crown: return "crown.fill"
        case .star: return "star.fill"
        case .heart: return "heart.fill"
        case .flame: return "flame.fill"
        case .moon: return "moon.fill"
        case .sun: return "sun.max.fill"
        case .tree: return "tree.fill"
        case .wolf: return "hare.fill"
        case .horse: return "figure.equestrian.sports"
        case .custom: return "square.and.pencil"
        }
    }
    
    var requiresPro: Bool {
        switch self {
        case .bell, .sword, .star, .heart:
            return false
        default:
            return true
        }
    }
}

// MARK: - Cape Styles

enum CapeStyle: String, Codable, CaseIterable, Identifiable {
    case none = "none"
    case standard = "standard"
    case flowing = "flowing"
    case tattered = "tattered"
    case royal = "royal"
    case hooded = "hooded"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .none: return "No Cape"
        case .standard: return "Standard"
        case .flowing: return "Flowing"
        case .tattered: return "Battle-Worn"
        case .royal: return "Royal"
        case .hooded: return "Hooded"
        }
    }
    
    var requiresPro: Bool {
        switch self {
        case .none, .standard:
            return false
        default:
            return true
        }
    }
}

// MARK: - Companions

enum Companion: String, Codable, CaseIterable, Identifiable {
    case dog = "dog"
    case falcon = "falcon"
    case dragon = "dragon"
    case cat = "cat"
    case owl = "owl"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .dog: return "Loyal Hound"
        case .falcon: return "Hunting Falcon"
        case .dragon: return "Baby Dragon"
        case .cat: return "Castle Cat"
        case .owl: return "Wise Owl"
        }
    }
    
    var sfSymbol: String {
        switch self {
        case .dog: return "dog.fill"
        case .falcon: return "bird.fill"
        case .dragon: return "flame.fill"
        case .cat: return "cat.fill"
        case .owl: return "owl"
        }
    }
    
    var requiresPro: Bool {
        true // All companions require Pro
    }
    
    /// Achievement required to unlock (if any)
    var requiredAchievement: Achievement? {
        switch self {
        case .dog: return .firstQuest
        case .falcon: return .earlyBird
        case .dragon: return .nuclear
        case .owl: return .nightWatch
        case .cat: return nil
        }
    }
}

// MARK: - Customization Helpers

extension KnightCustomization {
    
    /// Check if a specific item is available to the user
    static func isAvailable(
        helmet: HelmetStyle? = nil,
        color: KnightColor? = nil,
        emblem: ShieldEmblem? = nil,
        cape: CapeStyle? = nil,
        companion: Companion? = nil
    ) -> Bool {
        let settings = UserSettings.shared
        
        // Check Pro requirement
        if let h = helmet, h.requiresPro && !settings.isPro { return false }
        if let c = color, c.requiresPro && !settings.isPro { return false }
        if let e = emblem, e.requiresPro && !settings.isPro { return false }
        if let cp = cape, cp.requiresPro && !settings.isPro { return false }
        if let comp = companion, comp.requiresPro && !settings.isPro { return false }
        
        // Check achievement requirements
        if let h = helmet, let req = h.requiredAchievement {
            if !settings.isAchievementUnlocked(req) { return false }
        }
        if let comp = companion, let req = comp.requiredAchievement {
            if !settings.isAchievementUnlocked(req) { return false }
        }
        
        return true
    }
    
    /// Get all available helmets for current user
    static var availableHelmets: [HelmetStyle] {
        HelmetStyle.allCases.filter { isAvailable(helmet: $0) }
    }
    
    /// Get all available colors for current user
    static var availableColors: [KnightColor] {
        KnightColor.allCases.filter { isAvailable(color: $0) }
    }
}
