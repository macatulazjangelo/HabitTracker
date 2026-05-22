//
//  HabitTrackerTests.swift
//  HabitTrackerTests
//
//  Created by Zj Angelo on 2/3/26.
//

import Foundation
import Testing
@testable import HabitTracker

struct HabitTrackerTests {
    private let calendar = Calendar.current

    @Test func currentStreakCountsBackFromToday() async throws {
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 22)))
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
        let twoDaysAgo = try #require(calendar.date(byAdding: .day, value: -2, to: today))
        let habit = Habit(name: "Read", completedDays: [twoDaysAgo, yesterday, today])

        #expect(HabitStats.currentStreak(habit: habit, today: today) == 3)
    }

    @Test func currentStreakContinuesWhenTodayIsNotDoneYet() async throws {
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 22)))
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
        let twoDaysAgo = try #require(calendar.date(byAdding: .day, value: -2, to: today))
        let habit = Habit(name: "Stretch", completedDays: [twoDaysAgo, yesterday])

        #expect(HabitStats.currentStreak(habit: habit, today: today) == 2)
    }

    @Test func duplicateCompletionsOnlyCountOnce() async throws {
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 22)))
        let laterToday = try #require(calendar.date(byAdding: .hour, value: 6, to: today))
        let habit = Habit(name: "Water", completedDays: [today, laterToday])

        #expect(HabitStats.totalCompletions(habit: habit) == 1)
    }

    @Test func streakIsZeroAfterGap() async throws {
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 22)))
        let threeDaysAgo = try #require(calendar.date(byAdding: .day, value: -3, to: today))
        let habit = Habit(name: "Journal", completedDays: [threeDaysAgo])

        #expect(HabitStats.currentStreak(habit: habit, today: today) == 0)
    }

    @Test func mediumHabitRewardDefaultsToTwentyEnergy() async throws {
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 22)))
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
        let habit = Habit(name: "Walk", durationMinutes: 20, completedDays: [yesterday])
        let companion = Companion()

        let reward = GrowthCompanionService.reward(for: habit, allHabits: [habit], companion: companion, today: today)

        #expect(reward.xp == 20)
        #expect(reward.coins == 4)
    }

    @Test func companionLevelsUpWithEscalatingCurve() async throws {
        let habit = Habit(name: "Read", durationMinutes: 40)
        let companion = Companion(xp: 75)
        let reward = HabitReward(xp: 35, coins: 7, isComebackBonus: false)

        let result = GrowthCompanionService.apply(reward, to: companion, habit: habit, habits: [habit])

        #expect(result.didLevelUp)
        #expect(companion.level == 2)
        #expect(companion.xp == 30)
        #expect(companion.xpToNextLevel == 115)
    }

    @Test func levelUnlockAppearsAtLevelTwo() async throws {
        let companion = Companion(level: 2)
        let item = CompanionInventory.nextUnlock(for: companion, habits: [])

        #expect(CompanionInventory.unlockedItems(for: companion, habits: []).contains { $0.id == "small-plant" })
        #expect(item?.id == "cozy-rug")
    }

    @Test func comebackBonusAfterTwoInactiveDays() async throws {
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 5, day: 22)))
        let threeDaysAgo = try #require(calendar.date(byAdding: .day, value: -3, to: today))
        let habit = Habit(name: "Stretch", durationMinutes: 20, completedDays: [threeDaysAgo])
        let companion = Companion()

        let reward = GrowthCompanionService.reward(for: habit, allHabits: [habit], companion: companion, today: today)

        #expect(reward.isComebackBonus)
        #expect(reward.xp == 35)
    }
}
