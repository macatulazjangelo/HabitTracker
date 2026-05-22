//
//  HabitTrackerApp.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import SwiftUI
import SwiftData

@main
struct HabitTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Habit.self, JournalEntry.self, Companion.self, RewardEvent.self])
    }
}
