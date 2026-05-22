//
//  GrowthCompanionService.swift
//  HabitTracker
//

import Foundation

struct HabitReward {
    let xp: Int
    let coins: Int
    let isComebackBonus: Bool
}

struct CompanionRewardResult: Identifiable {
    let id = UUID()
    let habitName: String
    let xpAwarded: Int
    let coinsAwarded: Int
    let level: Int
    let xp: Int
    let xpToNextLevel: Int
    let didLevelUp: Bool
    let unlockedItem: InventoryItem?
    let message: String
}

enum GrowthCompanionService {
    static func xpToNextLevel(for level: Int) -> Int {
        80 + max(0, level - 1) * 35
    }

    static func reward(for habit: Habit, allHabits: [Habit], companion: Companion, today: Date = .now) -> HabitReward {
        let base = baseReward(for: habit)
        let streak = HabitStats.currentStreak(habit: habit, today: today)
        let streakBonus = streakBonusXP(for: streak)
        let comeback = shouldAwardComebackBonus(allHabits: allHabits, companion: companion, today: today)
        return HabitReward(
            xp: base.xp + streakBonus + (comeback ? 15 : 0),
            coins: base.coins,
            isComebackBonus: comeback
        )
    }

    static func apply(_ reward: HabitReward, to companion: Companion, habit: Habit, habits: [Habit], today: Date = .now) -> CompanionRewardResult {
        let levelBefore = companion.level
        var unlockedItem: InventoryItem?

        companion.xp += reward.xp
        companion.totalXP += reward.xp
        companion.coins += reward.coins
        companion.mood = reward.isComebackBonus ? .proud : .happy
        companion.updatedAt = today

        while companion.xp >= companion.xpToNextLevel {
            companion.xp -= companion.xpToNextLevel
            companion.level += 1
            companion.growthStage = min(6, 1 + ((companion.level - 1) / 2))
            if unlockedItem == nil {
                unlockedItem = CompanionInventory.items.first {
                    if case .level(companion.level) = $0.unlockCondition { true } else { false }
                }
            }
        }

        if reward.isComebackBonus {
            companion.lastComebackBonusAt = today.startOfDayLocal
        }

        return CompanionRewardResult(
            habitName: habit.name,
            xpAwarded: reward.xp,
            coinsAwarded: reward.coins,
            level: companion.level,
            xp: companion.xp,
            xpToNextLevel: companion.xpToNextLevel,
            didLevelUp: companion.level > levelBefore,
            unlockedItem: unlockedItem,
            message: message(for: reward, companion: companion)
        )
    }

    static func dailyMood(for companion: Companion, habits: [Habit], today: Date = .now) -> CompanionMood {
        if habits.contains(where: { HabitStats.isCompletedToday(habit: $0, today: today) }) {
            return .happy
        }
        if hasTwoDayGap(habits: habits, today: today) {
            return .resting
        }
        let hour = Calendar.current.component(.hour, from: today)
        return hour >= 21 ? .sleepy : companion.mood
    }

    private static func baseReward(for habit: Habit) -> (xp: Int, coins: Int) {
        switch habit.durationMinutes {
        case ..<12:
            (10, 2)
        case 12...35:
            (20, 4)
        default:
            (35, 7)
        }
    }

    private static func streakBonusXP(for streak: Int) -> Int {
        switch streak {
        case 7...:
            12
        case 3...6:
            10
        case 2:
            5
        default:
            0
        }
    }

    private static func shouldAwardComebackBonus(allHabits: [Habit], companion: Companion, today: Date) -> Bool {
        let todayStart = today.startOfDayLocal
        if companion.lastComebackBonusAt?.isSameDay(as: todayStart) == true {
            return false
        }
        return hasTwoDayGap(habits: allHabits, today: today)
    }

    private static func hasTwoDayGap(habits: [Habit], today: Date) -> Bool {
        let calendar = Calendar.current
        guard
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today.startOfDayLocal),
            let twoDaysAgo = calendar.date(byAdding: .day, value: -2, to: today.startOfDayLocal)
        else {
            return false
        }
        let allDays = habits.flatMap(\.completedDays)
        guard !allDays.isEmpty else { return false }
        return !allDays.containsSameDay(yesterday) && !allDays.containsSameDay(twoDaysAgo)
    }

    private static func message(for reward: HabitReward, companion: Companion) -> String {
        if reward.isComebackBonus {
            return "Welcome back. \(companion.name) saved a little energy for this restart."
        }
        return "\(companion.name) grew a little stronger."
    }
}
