//
//  HabitStats.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import Foundation

struct HabitStats {
    static func isCompletedToday(habit: Habit, today: Date = .now) -> Bool {
        habit.completedDays.containsSameDay(today)
    }

    static func totalCompletions(habit: Habit) -> Int {
        habit.completedDays.uniqueStartOfDaysSorted().count
    }

    static func completionCounts(for habit: Habit) -> [Date: Int] {
        Dictionary(
            grouping: habit.completedDays.map(\.startOfDayLocal),
            by: { $0 }
        )
        .mapValues { days in min(days.count, 1) }
    }

    static func completionCounts(for habits: [Habit]) -> [Date: Int] {
        habits.reduce(into: [Date: Int]()) { counts, habit in
            for day in habit.completedDays.uniqueStartOfDaysSorted() {
                counts[day.startOfDayLocal, default: 0] += 1
            }
        }
    }

    static func currentStreak(habit: Habit, today: Date = .now) -> Int {
        let days = habit.completedDays.uniqueStartOfDaysSorted()
        guard !days.isEmpty else { return 0 }

        let cal = Calendar.current
        let todayStart = today.startOfDayLocal

        // Anchor: today if done today, else yesterday if done yesterday
        let anchor: Date
        if days.contains(todayStart) {
            anchor = todayStart
        } else {
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: todayStart) else { return 0 }
            anchor = yesterday
            if !days.contains(anchor) { return 0 }
        }

        var streak = 0
        var cursor = anchor
        let set = Set(days)

        while set.contains(cursor) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = prev
        }
        return streak
    }
}
