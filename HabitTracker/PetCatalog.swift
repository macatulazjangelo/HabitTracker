//
//  PetCatalog.swift
//  HabitTracker
//
//  Created by Codex on 5/22/26.
//

import SwiftUI

enum PetMode: String, CaseIterable, Identifiable {
    case habit
    case shared

    var id: String { rawValue }

    var title: String {
        switch self {
        case .habit: "One pet"
        case .shared: "Main pet"
        }
    }

    var description: String {
        switch self {
        case .habit: "This habit grows its own companion."
        case .shared: "This habit helps your main companion grow."
        }
    }
}

struct PetCharacter: Identifiable, Hashable {
    let id: String
    let name: String
    let symbolName: String
    let personality: String
    let pixelKind: PixelPetKind
}

struct HabitTheme: Identifiable, Hashable {
    let id: String
    let name: String
    let tint: Color
    let background: Color
}

enum PetCatalog {
    static let pets: [PetCharacter] = [
        PetCharacter(id: "sprout", name: "Sprout", symbolName: "leaf.fill", personality: "Steady and fresh", pixelKind: .sprout),
        PetCharacter(id: "ember", name: "Ember", symbolName: "flame.fill", personality: "Bright and bold", pixelKind: .ember),
        PetCharacter(id: "drop", name: "Ripple", symbolName: "drop.fill", personality: "Calm and clear", pixelKind: .drop),
        PetCharacter(id: "spark", name: "Nori", symbolName: "bolt.heart.fill", personality: "Quick and cheerful", pixelKind: .spark),
        PetCharacter(id: "luna", name: "Luna", symbolName: "moon.stars.fill", personality: "Quiet and patient", pixelKind: .luna),
        PetCharacter(id: "pippin", name: "Pippin", symbolName: "pawprint.fill", personality: "Playful and loyal", pixelKind: .pippin)
    ]

    static let themes: [HabitTheme] = [
        HabitTheme(id: "mint", name: "Mint", tint: .green, background: Color(red: 0.88, green: 0.97, blue: 0.91)),
        HabitTheme(id: "coral", name: "Coral", tint: .pink, background: Color(red: 1.00, green: 0.90, blue: 0.87)),
        HabitTheme(id: "sky", name: "Sky", tint: .blue, background: Color(red: 0.88, green: 0.95, blue: 1.00)),
        HabitTheme(id: "sun", name: "Sun", tint: .orange, background: Color(red: 1.00, green: 0.95, blue: 0.82)),
        HabitTheme(id: "plum", name: "Plum", tint: .purple, background: Color(red: 0.94, green: 0.90, blue: 1.00))
    ]

    static func pet(for id: String) -> PetCharacter {
        pets.first { $0.id == id } ?? pets[0]
    }

    static func theme(for id: String) -> HabitTheme {
        themes.first { $0.id == id } ?? themes[0]
    }

    static func growthStage(for streak: Int) -> String {
        switch streak {
        case 0...2: "Seedling"
        case 3...6: "Growing"
        case 7...13: "Blooming"
        case 14...29: "Radiant"
        default: "Legendary"
        }
    }

    static func progressToNextStage(for streak: Int) -> Double {
        let currentRange: ClosedRange<Int>
        switch streak {
        case 0...2: currentRange = 0...3
        case 3...6: currentRange = 3...7
        case 7...13: currentRange = 7...14
        case 14...29: currentRange = 14...30
        default: return 1
        }

        let completed = max(0, streak - currentRange.lowerBound)
        let total = max(1, currentRange.upperBound - currentRange.lowerBound)
        return min(1, Double(completed) / Double(total))
    }
}
