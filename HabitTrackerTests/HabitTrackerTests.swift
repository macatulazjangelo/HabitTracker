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
}
