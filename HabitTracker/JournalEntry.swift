//
//  JournalEntry.swift
//  HabitTracker
//
//  Created by Codex on 5/22/26.
//

import Foundation
import SwiftData

@Model
final class JournalEntry {
    var id: UUID
    var habitID: UUID
    var body: String
    var createdAt: Date

    init(habitID: UUID, body: String, createdAt: Date = .now) {
        self.id = UUID()
        self.habitID = habitID
        self.body = body
        self.createdAt = createdAt
    }
}
