//
//  Habit.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import Foundation
import SwiftData

@Model
final class Habit {
    var id: UUID
    var name: String
    var createdAt: Date
    var reminderHour: Int = 21
    var reminderMinute: Int = 0
    var overdueMinutes: Int = 60
    var petID: String = "sprout"
    var petMode: String = "habit"
    var themeID: String = "mint"
    // IMPORTANT: must NOT be private, and MUST have a default value for migration.
    var completedDaysBlob: Data = Data()

    init(
        name: String,
        createdAt: Date = .now,
        reminderHour: Int = 21,
        reminderMinute: Int = 0,
        overdueMinutes: Int = 60,
        petID: String = "sprout",
        petMode: String = "habit",
        themeID: String = "mint",
        completedDays: [Date] = [])
    {
        self.id = UUID()
        self.name = name
        self.createdAt = createdAt
        self.completedDaysBlob = Habit.encodeDays(completedDays)
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.overdueMinutes = overdueMinutes
        self.petID = petID
        self.petMode = petMode
        self.themeID = themeID
    }

    var completedDays: [Date] {
        get { Habit.decodeDays(completedDaysBlob) }
        set { completedDaysBlob = Habit.encodeDays(newValue) }
    }

    private static func encodeDays(_ days: [Date]) -> Data {
        let normalized = days.map { Calendar.current.startOfDay(for: $0) }
        let fmt = ISO8601DateFormatter()
        let strings = normalized.map { fmt.string(from: $0) }
        return (try? JSONEncoder().encode(strings)) ?? Data()
    }

    private static func decodeDays(_ data: Data) -> [Date] {
        guard !data.isEmpty else { return [] }
        let fmt = ISO8601DateFormatter()
        guard let strings = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return strings.compactMap { fmt.date(from: $0) }
            .map { Calendar.current.startOfDay(for: $0) }
    }
}
