//
//  Companion.swift
//  HabitTracker
//

import Foundation
import SwiftData

@Model
final class Companion {
    var id: UUID
    var name: String
    var level: Int
    var xp: Int
    var totalXP: Int
    var coins: Int
    var moodRawValue: String
    var growthStage: Int
    var equippedCosmeticIdsBlob: Data
    var equippedRoomItemIdsBlob: Data
    var createdAt: Date
    var updatedAt: Date
    var lastComebackBonusAt: Date?

    init(
        name: String = "Mochi",
        level: Int = 1,
        xp: Int = 0,
        totalXP: Int = 0,
        coins: Int = 0,
        mood: CompanionMood = .neutral,
        growthStage: Int = 1,
        equippedCosmeticIds: [String] = [],
        equippedRoomItemIds: [String] = [],
        createdAt: Date = .now,
        updatedAt: Date = .now,
        lastComebackBonusAt: Date? = nil
    ) {
        self.id = UUID()
        self.name = name
        self.level = level
        self.xp = xp
        self.totalXP = totalXP
        self.coins = coins
        self.moodRawValue = mood.rawValue
        self.growthStage = growthStage
        self.equippedCosmeticIdsBlob = Companion.encodeIDs(equippedCosmeticIds)
        self.equippedRoomItemIdsBlob = Companion.encodeIDs(equippedRoomItemIds)
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lastComebackBonusAt = lastComebackBonusAt
    }

    var mood: CompanionMood {
        get { CompanionMood(rawValue: moodRawValue) ?? .neutral }
        set { moodRawValue = newValue.rawValue }
    }

    var xpToNextLevel: Int {
        GrowthCompanionService.xpToNextLevel(for: level)
    }

    var equippedCosmeticIds: [String] {
        get { Companion.decodeIDs(equippedCosmeticIdsBlob) }
        set { equippedCosmeticIdsBlob = Companion.encodeIDs(newValue) }
    }

    var equippedRoomItemIds: [String] {
        get { Companion.decodeIDs(equippedRoomItemIdsBlob) }
        set { equippedRoomItemIdsBlob = Companion.encodeIDs(newValue) }
    }

    private static func encodeIDs(_ ids: [String]) -> Data {
        (try? JSONEncoder().encode(ids)) ?? Data()
    }

    private static func decodeIDs(_ data: Data) -> [String] {
        guard !data.isEmpty else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }
}

enum CompanionMood: String, CaseIterable {
    case neutral
    case happy
    case proud
    case sleepy
    case excited
    case resting

    var line: String {
        switch self {
        case .neutral:
            "ready to grow with you today."
        case .happy:
            "is glowing from today’s effort."
        case .proud:
            "is proud of this small win."
        case .sleepy:
            "is taking things slowly today."
        case .excited:
            "can feel the routine getting stronger."
        case .resting:
            "rested yesterday. No reset, just restart."
        }
    }

    var petMood: PetMood {
        switch self {
        case .happy, .proud:
            .happy
        case .excited:
            .excited
        case .neutral, .sleepy, .resting:
            .idle
        }
    }
}

@Model
final class RewardEvent {
    var id: UUID
    var typeRawValue: String
    var habitID: UUID?
    var habitName: String
    var xpAwarded: Int
    var coinsAwarded: Int
    var itemUnlockedId: String?
    var message: String
    var createdAt: Date

    init(
        type: RewardEventType,
        habitID: UUID? = nil,
        habitName: String = "",
        xpAwarded: Int,
        coinsAwarded: Int,
        itemUnlockedId: String? = nil,
        message: String,
        createdAt: Date = .now
    ) {
        self.id = UUID()
        self.typeRawValue = type.rawValue
        self.habitID = habitID
        self.habitName = habitName
        self.xpAwarded = xpAwarded
        self.coinsAwarded = coinsAwarded
        self.itemUnlockedId = itemUnlockedId
        self.message = message
        self.createdAt = createdAt
    }

    var type: RewardEventType {
        RewardEventType(rawValue: typeRawValue) ?? .habitCompleted
    }
}

enum RewardEventType: String {
    case habitCompleted
    case streakBonus
    case levelUp
    case itemUnlocked
    case recoveryBonus
    case dailySummary
}

struct InventoryItem: Identifiable, Hashable {
    let id: String
    let type: InventoryItemType
    let name: String
    let description: String
    let rarity: InventoryRarity
    let unlockCondition: UnlockCondition
    let symbolName: String
}

enum InventoryItemType: String {
    case petAccessory
    case roomDecoration
    case gardenPlant
    case background
    case badge
}

enum InventoryRarity: String {
    case common
    case rare
    case epic
    case seasonal
}

enum UnlockCondition: Hashable {
    case level(Int)
    case totalHabitsCompleted(Int)
    case streak(Int)
}

enum CompanionInventory {
    static let items: [InventoryItem] = [
        InventoryItem(id: "small-plant", type: .roomDecoration, name: "Small Plant", description: "A fresh corner for the room.", rarity: .common, unlockCondition: .level(2), symbolName: "leaf.fill"),
        InventoryItem(id: "cozy-rug", type: .roomDecoration, name: "Cozy Rug", description: "Makes the room feel softer.", rarity: .common, unlockCondition: .level(3), symbolName: "rectangle.fill"),
        InventoryItem(id: "desk-lamp", type: .roomDecoration, name: "Desk Lamp", description: "A warm light for evening habits.", rarity: .common, unlockCondition: .level(4), symbolName: "lamp.desk.fill"),
        InventoryItem(id: "tiny-backpack", type: .petAccessory, name: "Tiny Backpack", description: "For little daily adventures.", rarity: .rare, unlockCondition: .level(5), symbolName: "backpack.fill"),
        InventoryItem(id: "window-view", type: .background, name: "Window View", description: "A calmer place to restart.", rarity: .rare, unlockCondition: .level(6), symbolName: "window.vertical.closed"),
        InventoryItem(id: "bookshelf", type: .roomDecoration, name: "Bookshelf", description: "Built by repeated effort.", rarity: .rare, unlockCondition: .level(7), symbolName: "books.vertical.fill"),
        InventoryItem(id: "garden-pot", type: .gardenPlant, name: "Garden Pot", description: "A visible record of consistency.", rarity: .rare, unlockCondition: .level(8), symbolName: "tree.fill"),
        InventoryItem(id: "star-cushion", type: .roomDecoration, name: "Star Cushion", description: "A little celebration spot.", rarity: .epic, unlockCondition: .level(9), symbolName: "star.fill"),
        InventoryItem(id: "special-color", type: .petAccessory, name: "Special Color", description: "A companion glow for long-term care.", rarity: .epic, unlockCondition: .level(10), symbolName: "paintpalette.fill"),
        InventoryItem(id: "seven-day-badge", type: .badge, name: "Seven Day Badge", description: "Unlocked by a 7-day habit streak.", rarity: .rare, unlockCondition: .streak(7), symbolName: "7.circle.fill")
    ]

    static func item(for id: String?) -> InventoryItem? {
        guard let id else { return nil }
        return items.first { $0.id == id }
    }

    static func unlockedItems(for companion: Companion, habits: [Habit]) -> [InventoryItem] {
        items.filter { isUnlocked($0, companion: companion, habits: habits) }
    }

    static func nextUnlock(for companion: Companion, habits: [Habit]) -> InventoryItem? {
        items.first { !isUnlocked($0, companion: companion, habits: habits) }
    }

    static func isUnlocked(_ item: InventoryItem, companion: Companion, habits: [Habit]) -> Bool {
        switch item.unlockCondition {
        case .level(let level):
            companion.level >= level
        case .totalHabitsCompleted(let total):
            habits.reduce(0) { $0 + HabitStats.totalCompletions(habit: $1) } >= total
        case .streak(let streak):
            habits.contains { HabitStats.currentStreak(habit: $0) >= streak }
        }
    }

    static func unlockCopy(for item: InventoryItem) -> String {
        switch item.unlockCondition {
        case .level(let level):
            "Unlock at Level \(level)"
        case .totalHabitsCompleted(let total):
            "Unlock after \(total) total check-ins"
        case .streak(let streak):
            "Unlock with a \(streak)-day habit streak"
        }
    }
}
