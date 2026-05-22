//
//  ContentView.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Habit.createdAt, order: .forward) private var habits: [Habit]
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var journalEntries: [JournalEntry]

    @State private var showingAddHabit = false
    @State private var showingStyleLab = false
    @State private var habitToComplete: Habit?
    @State private var habitToDelete: Habit?
    @State private var selectedHabit: Habit?
    @State private var deletingHabitIDs: Set<UUID> = []

    private var completedToday: Int {
        visibleHabits.filter { HabitStats.isCompletedToday(habit: $0) }.count
    }

    private var visibleHabits: [Habit] {
        habits.filter { !deletingHabitIDs.contains($0.id) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TodayHeader(completed: completedToday, total: visibleHabits.count, habits: visibleHabits)
                        .listRowInsets(EdgeInsets(top: 14, leading: 16, bottom: 8, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }

                if visibleHabits.isEmpty {
                    Section {
                        EmptyHabitsView {
                            showingAddHabit = true
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 16, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        ForEach(visibleHabits) { habit in
                            HabitCard(habit: habit, onOpen: {
                                selectedHabit = habit
                            }) {
                                startCheckIn(for: habit)
                            }
                            .listRowInsets(EdgeInsets(top: 7, leading: 16, bottom: 7, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    habitToDelete = habit
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .accessibilityLabel("Delete \(habit.name)")
                            }
                        }
                    } header: {
                        Text("Today")
                            .font(.headline)
                            .textCase(nil)
                            .foregroundStyle(.primary)
                    }
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(AppBackground())
            .navigationTitle("Habits")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $selectedHabit) { habit in
                HabitDetailView(habit: habit)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingStyleLab = true
                    } label: {
                        Image(systemName: "wand.and.stars")
                    }
                    .accessibilityLabel("Open style lab")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddHabit = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .accessibilityLabel("Add habit")
                }
            }
            .sheet(isPresented: $showingAddHabit) {
                AddHabitView()
            }
            .sheet(isPresented: $showingStyleLab) {
                StyleLabView()
            }
            .sheet(item: $habitToComplete) { habit in
                CompleteHabitSheet(habit: habit) { note in
                    complete(habit, note: note)
                }
            }
            .alert("Delete habit?", isPresented: deleteAlertBinding) {
                Button("Cancel", role: .cancel) {
                    habitToDelete = nil
                }
                Button("Delete", role: .destructive) {
                    if let habitToDelete {
                        beginDelete(habitToDelete)
                    }
                    habitToDelete = nil
                }
            } message: {
                Text("This removes the habit, its progress, and related journal entries.")
            }
            .animation(.smooth(duration: 0.22), value: visibleHabits.map(\.id))
        }
    }

    private var deleteAlertBinding: Binding<Bool> {
        Binding(
            get: { habitToDelete != nil },
            set: { isPresented in
                if !isPresented {
                    habitToDelete = nil
                }
            }
        )
    }

    private func startCheckIn(for habit: Habit) {
        let today = Date.now.startOfDayLocal

        if habit.completedDays.containsSameDay(today) {
            habit.completedDays = habit.completedDays.removingSameDay(today)
            try? modelContext.save()
        } else {
            habitToComplete = habit
        }
    }

    private func complete(_ habit: Habit, note: String) {
        let today = Date.now.startOfDayLocal
        if !habit.completedDays.containsSameDay(today) {
            habit.completedDays.append(today)
        }
        modelContext.insert(JournalEntry(habitID: habit.id, body: note))
        try? modelContext.save()
    }

    private func beginDelete(_ habit: Habit) {
        withAnimation(.smooth(duration: 0.2)) {
            _ = deletingHabitIDs.insert(habit.id)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            delete(habit)
            deletingHabitIDs.remove(habit.id)
        }
    }

    private func delete(_ habit: Habit) {
        for entry in journalEntries where entry.habitID == habit.id {
            modelContext.delete(entry)
        }
        modelContext.delete(habit)
        try? modelContext.save()
    }
}

private struct TodayHeader: View {
    let completed: Int
    let total: Int
    let habits: [Habit]
    @State private var activityRange: ActivityRange = .quarter

    private var progress: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                Image("AppLogo")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 58, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(.white.opacity(0.7), lineWidth: 1)
                    }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Care for today")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))

                    Text(total == 0 ? "Choose a companion and start small." : "\(completed) of \(total) habits complete")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
            }

            VStack(alignment: .leading, spacing: 8) {
                ProgressView(value: progress)
                    .tint(.green)
                    .scaleEffect(x: 1, y: 1.4, anchor: .center)

                HStack {
                    Text(total == 0 ? "No habits yet" : "\(Int(progress * 100))% complete")
                    Spacer()
                    Text(Date.now.formatted(date: .abbreviated, time: .omitted))
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Activity")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(activityRange == .year ? "Past year" : "Last \(activityRange.weeks) weeks")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Picker("Activity range", selection: $activityRange) {
                    ForEach(ActivityRange.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)

                ActivityGridView(dateCounts: HabitStats.completionCounts(for: habits), tint: .green, range: activityRange)
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color.green.opacity(0.08),
                    Color.cyan.opacity(0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.55), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.07), radius: 24, y: 12)
    }
}

private struct HabitCard: View {
    @Bindable var habit: Habit
    let onOpen: () -> Void
    let onToggleToday: () -> Void

    var body: some View {
        let pet = PetCatalog.pet(for: habit.petID)
        let theme = PetCatalog.theme(for: habit.themeID)
        let doneToday = HabitStats.isCompletedToday(habit: habit)
        let streak = HabitStats.currentStreak(habit: habit)
        let total = HabitStats.totalCompletions(habit: habit)
        let stage = PetCatalog.growthStage(for: streak)
        let progress = PetCatalog.progressToNextStage(for: streak)

        HStack(spacing: 14) {
            PetAvatarView(pet: pet, theme: theme, size: 76, mood: doneToday ? .happy : .idle)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(habit.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if habit.petMode == PetMode.shared.rawValue {
                        Image(systemName: "person.2.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Main pet habit")
                    }
                }

                Text(doneToday ? "\(pet.name) is happy" : "\(pet.name) is \(stage.lowercased())")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                ProgressView(value: progress)
                    .tint(theme.tint)

                HStack(spacing: 8) {
                    Text("\(streak)-day streak · \(total) total")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text("Details")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(theme.tint)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(theme.background.opacity(0.85), in: Capsule())
                }
            }

            Spacer(minLength: 8)

            Button(action: onToggleToday) {
                Image(systemName: doneToday ? "checkmark.circle.fill" : "pencil.circle.fill")
                    .font(.title2)
                    .foregroundStyle(doneToday ? .green : theme.tint)
                    .frame(width: 44, height: 44)
                    .background(theme.background.opacity(0.75), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(doneToday ? "Mark not done today" : "Write journal and complete")
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    theme.background.opacity(0.55)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(doneToday ? .green.opacity(0.22) : theme.tint.opacity(0.16), lineWidth: 1)
        }
        .shadow(color: theme.tint.opacity(0.1), radius: 18, y: 8)
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onTapGesture(perform: onOpen)
        .accessibilityAddTraits(.isButton)
    }
}

private struct EmptyHabitsView: View {
    let addHabit: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            PetAvatarView(pet: PetCatalog.pets[0], theme: PetCatalog.themes[0], size: 92, mood: .happy)

            VStack(spacing: 6) {
                Text("Start with one daily care moment")
                    .font(.headline)

                Text("Pick a habit, choose a companion, and let consistency do the growing.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button(action: addHabit) {
                Label("Add Habit", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(22)
        .background(Color(.systemBackground).opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.65), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.06), radius: 18, y: 8)
    }
}

private struct AppBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(.systemGroupedBackground),
                Color.green.opacity(0.06),
                Color.cyan.opacity(0.04),
                Color(.systemGroupedBackground)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}
