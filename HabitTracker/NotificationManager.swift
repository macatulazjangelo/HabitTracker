//
//  NotificationManager.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestAuthorizationIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    private func ids(for habit: Habit) -> (reminder: String, overdue: String) {
        ("habit.\(habit.id.uuidString).reminder",
         "habit.\(habit.id.uuidString).overdue")
    }

    func cancelNotifications(for habit: Habit) {
        let center = UNUserNotificationCenter.current()
        let pair = ids(for: habit)
        center.removePendingNotificationRequests(withIdentifiers: [pair.reminder, pair.overdue])
    }

    /// Schedules two *daily* local notifications:
    /// - Reminder at (reminderHour:reminderMinute)
    /// - Overdue at reminder time + overdueMinutes
    func scheduleDailyNotifications(for habit: Habit) async {
        let center = UNUserNotificationCenter.current()

        // Remove previous scheduled requests for this habit
        cancelNotifications(for: habit)

        let pair = ids(for: habit)

        // 1) Reminder
        let reminderContent = UNMutableNotificationContent()
        reminderContent.title = habit.name
        reminderContent.body = "Time to do your habit."
        reminderContent.sound = .default

        var reminderComponents = DateComponents()
        reminderComponents.calendar = Calendar.current
        reminderComponents.hour = habit.reminderHour
        reminderComponents.minute = habit.reminderMinute

        let reminderTrigger = UNCalendarNotificationTrigger(dateMatching: reminderComponents, repeats: true)
        let reminderReq = UNNotificationRequest(identifier: pair.reminder, content: reminderContent, trigger: reminderTrigger)
        try? await center.add(reminderReq)

        // 2) Overdue
        let overdueContent = UNMutableNotificationContent()
        overdueContent.title = habit.name
        overdueContent.body = "Your garden can still grow today. One small win is enough."
        overdueContent.sound = .default

        let baseTotal = habit.reminderHour * 60 + habit.reminderMinute
        let total = baseTotal + max(0, habit.overdueMinutes)

        var overdueComponents = DateComponents()
        overdueComponents.calendar = Calendar.current
        overdueComponents.hour = (total / 60) % 24
        overdueComponents.minute = total % 60

        let overdueTrigger = UNCalendarNotificationTrigger(dateMatching: overdueComponents, repeats: true)
        let overdueReq = UNNotificationRequest(identifier: pair.overdue, content: overdueContent, trigger: overdueTrigger)
        try? await center.add(overdueReq)
    }
}
