//
//  Date+Helpers.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import Foundation

extension Date {
    var startOfDayLocal: Date {
        Calendar.current.startOfDay(for: self)
    }

    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }
}

extension Array where Element == Date {
    func containsSameDay(_ date: Date) -> Bool {
        self.contains { $0.isSameDay(as: date) }
    }

    func removingSameDay(_ date: Date) -> [Date] {
        self.filter { !$0.isSameDay(as: date) }
    }

    func uniqueStartOfDaysSorted() -> [Date] {
        let normalized = self.map { $0.startOfDayLocal }
        let unique = Array(Set(normalized))
        return unique.sorted()
    }
}
