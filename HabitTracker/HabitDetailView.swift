//
//  HabitDetailView.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import SwiftUI
import SwiftData
import UserNotifications

struct HabitDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var habit: Habit
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var allJournalEntries: [JournalEntry]

    @State private var reminderTime: Date = .now
    @State private var permissionDenied = false
    @State private var journalText = ""
    @State private var showingCheckIn = false
    @State private var activityRange: ActivityRange = .quarter
    @State private var showingEditHabit = false

    private var journalEntries: [JournalEntry] {
        allJournalEntries.filter { $0.habitID == habit.id }
    }

    private var trimmedJournalText: String {
        journalText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        let doneToday = HabitStats.isCompletedToday(habit: habit)
        let streak = HabitStats.currentStreak(habit: habit)
        let total = HabitStats.totalCompletions(habit: habit)
        let pet = PetCatalog.pet(for: habit.petID)
        let theme = PetCatalog.theme(for: habit.themeID)
        let stage = PetCatalog.growthStage(for: streak)

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                DetailHero(
                    habit: habit,
                    pet: pet,
                    theme: theme,
                    stage: stage,
                    streak: streak,
                    total: total,
                    doneToday: doneToday
                ) {
                    startCheckIn(doneToday: doneToday)
                }

                DetailSection(title: "Journal", tint: theme.tint) {
                    VStack(alignment: .leading, spacing: 12) {
                        TextEditor(text: $journalText)
                            .frame(minHeight: 96)
                            .padding(8)
                            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(alignment: .topLeading) {
                                if journalText.isEmpty {
                                    Text("What did you actually do today?")
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 16)
                                        .allowsHitTesting(false)
                                }
                            }
                            .onChange(of: journalText) { _, newValue in
                                if newValue.count > 600 {
                                    journalText = String(newValue.prefix(600))
                                }
                            }

                        Button {
                            addJournalEntry()
                        } label: {
                            Label("Save Entry", systemImage: "square.and.pencil")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(trimmedJournalText.isEmpty)

                        if journalEntries.isEmpty {
                            Text("No journal entries yet.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            ForEach(journalEntries.prefix(5)) { entry in
                                JournalEntryRow(entry: entry)
                            }
                        }
                    }
                }

                DetailSection(title: "Activity", tint: theme.tint) {
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Activity range", selection: $activityRange) {
                            ForEach(ActivityRange.allCases) { range in
                                Text(range.rawValue).tag(range)
                            }
                        }
                        .pickerStyle(.segmented)

                        ActivityGridView(dateCounts: HabitStats.completionCounts(for: habit), tint: theme.tint, range: activityRange)

                        Text("Each square is a day. Darker days mean this companion was cared for.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                DetailSection(title: "Recent days", tint: theme.tint) {
                    let days = habit.completedDays.uniqueStartOfDaysSorted().reversed()

                    if days.isEmpty {
                        Text("No completed days yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                            ForEach(Array(days.prefix(14)), id: \.self) { date in
                                Text(date.formatted(date: .abbreviated, time: .omitted))
                                    .font(.caption.weight(.semibold))
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity)
                                    .background(theme.background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                        }
                    }
                }

                DetailSection(title: "Reminders", tint: theme.tint) {
                    VStack(alignment: .leading, spacing: 12) {
                        DatePicker("Daily time", selection: $reminderTime, displayedComponents: .hourAndMinute)

                        Stepper(value: $habit.overdueMinutes, in: 0...360, step: 15) {
                            Text("Overdue after \(habit.overdueMinutes) min")
                        }

                        if permissionDenied {
                            Text("Notifications are disabled. Enable them in Settings.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        Button {
                            Task { await enableOrReschedule() }
                        } label: {
                            Label("Enable Reminders", systemImage: "bell.badge")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            .padding()
        }
        .background(DetailBackground(theme: theme))
        .navigationTitle("Habit")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingEditHabit = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("Edit habit")
            }
        }
        .sheet(isPresented: $showingCheckIn) {
            CompleteHabitSheet(habit: habit) { note in
                complete(note: note)
            }
        }
        .sheet(isPresented: $showingEditHabit) {
            EditHabitView(habit: habit)
        }
        .onAppear {
            reminderTime = Calendar.current.date(
                bySettingHour: habit.reminderHour,
                minute: habit.reminderMinute,
                second: 0,
                of: .now
            ) ?? .now
        }
        .onChange(of: reminderTime) { _, newValue in
            let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            habit.reminderHour = comps.hour ?? habit.reminderHour
            habit.reminderMinute = comps.minute ?? habit.reminderMinute
            try? modelContext.save()
        }
    }

    private func startCheckIn(doneToday: Bool) {
        let today = Date.now.startOfDayLocal

        if doneToday || habit.completedDays.containsSameDay(today) {
            habit.completedDays = habit.completedDays.removingSameDay(today)
            try? modelContext.save()
        } else {
            showingCheckIn = true
        }
    }

    private func complete(note: String) {
        let today = Date.now.startOfDayLocal
        if !habit.completedDays.containsSameDay(today) {
            habit.completedDays.append(today)
        }
        modelContext.insert(JournalEntry(habitID: habit.id, body: note))
        try? modelContext.save()
    }

    private func addJournalEntry() {
        guard !trimmedJournalText.isEmpty else { return }

        modelContext.insert(JournalEntry(habitID: habit.id, body: trimmedJournalText))
        journalText = ""
        try? modelContext.save()
    }

    private func enableOrReschedule() async {
        let ok = await NotificationManager.shared.requestAuthorizationIfNeeded()
        await MainActor.run { permissionDenied = !ok }
        guard ok else { return }

        await NotificationManager.shared.scheduleDailyNotifications(for: habit)
    }
}

private struct DetailHero: View {
    @Bindable var habit: Habit
    let pet: PetCharacter
    let theme: HabitTheme
    let stage: String
    let streak: Int
    let total: Int
    let doneToday: Bool
    let checkIn: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack(alignment: .top, spacing: 18) {
                PetAvatarView(pet: pet, theme: theme, size: 146, mood: doneToday ? .happy : .excited)

                VStack(alignment: .leading, spacing: 8) {
                    Text(habit.name)
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .lineLimit(2)

                    Text("\(pet.name) · \(stage)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.tint)

                    Text(doneToday ? "Already cared for today." : "Write a quick note to make today's care count.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 12) {
                StatPill(value: "\(streak)", label: "Streak", tint: theme.tint)
                StatPill(value: "\(total)", label: "Done", tint: theme.tint)
                StatPill(value: habit.petMode == PetMode.shared.rawValue ? "Main" : "Solo", label: "Pet", tint: theme.tint)
            }

            Button {
                checkIn()
            } label: {
                Label(doneToday ? "Done Today" : "Write Check-In", systemImage: doneToday ? "checkmark.circle.fill" : "square.and.pencil")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(doneToday ? .green : theme.tint)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    theme.background.opacity(0.9),
                    Color.green.opacity(0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.6), lineWidth: 1)
        }
        .shadow(color: theme.tint.opacity(0.16), radius: 28, y: 14)
    }
}

private struct StatPill: View {
    let value: String
    let label: String
    var tint: Color = .green

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(tint)

            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct DetailSection<Content: View>: View {
    let title: String
    var tint: Color = .green
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(tint)
                    .frame(width: 4, height: 18)

                Text(title)
                    .font(.headline)
            }

            content
        }
        .padding(16)
        .background(Color(.systemBackground).opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(tint.opacity(0.1), lineWidth: 1)
        }
    }
}

private struct DetailBackground: View {
    let theme: HabitTheme

    var body: some View {
        LinearGradient(
            colors: [
                Color(.systemGroupedBackground),
                theme.background.opacity(0.55),
                Color(.systemGroupedBackground)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

private struct JournalEntryRow: View {
    let entry: JournalEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(entry.body)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
