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
    var durationMinutes: Int = 10
    var isKeystone: Bool = false
    var deferredUntil: Date?
    var petID: String = "sprout"
    var petMode: String = "habit"
    var themeID: String = "mint"
    var completedDaysBlob: Data = Data()
    var skippedDaysBlob: Data = Data()

    init(
        name: String,
        createdAt: Date = .now,
        reminderHour: Int = 21,
        reminderMinute: Int = 0,
        overdueMinutes: Int = 60,
        durationMinutes: Int = 10,
        isKeystone: Bool = false,
        deferredUntil: Date? = nil,
        petID: String = "sprout",
        petMode: String = "habit",
        themeID: String = "mint",
        completedDays: [Date] = [],
        skippedDays: [Date] = [])
    {
        self.id = UUID()
        self.name = name
        self.createdAt = createdAt
        self.completedDaysBlob = Habit.encodeDays(completedDays)
        self.skippedDaysBlob = Habit.encodeDays(skippedDays)
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.overdueMinutes = overdueMinutes
        self.durationMinutes = durationMinutes
        self.isKeystone = isKeystone
        self.deferredUntil = deferredUntil
        self.petID = petID
        self.petMode = petMode
        self.themeID = themeID
    }

    var completedDays: [Date] {
        get { Habit.decodeDays(completedDaysBlob) }
        set { completedDaysBlob = Habit.encodeDays(newValue) }
    }

    var skippedDays: [Date] {
        get { Habit.decodeDays(skippedDaysBlob) }
        set { skippedDaysBlob = Habit.encodeDays(newValue) }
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
