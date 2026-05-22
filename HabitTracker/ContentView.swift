//
//  ContentView.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import SwiftUI
import SwiftData
import UIKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Habit.createdAt, order: .forward) private var habits: [Habit]
    @Query(sort: \JournalEntry.createdAt, order: .reverse) private var journalEntries: [JournalEntry]
    @Query private var companions: [Companion]
    @Query(sort: \RewardEvent.createdAt, order: .reverse) private var rewardEvents: [RewardEvent]

    @State private var showingAddHabit = false
    @State private var showingStyleLab = false
    @State private var habitToComplete: Habit?
    @State private var habitToDelete: Habit?
    @State private var selectedHabit: Habit?
    @State private var deletingHabitIDs: Set<UUID> = []
    @State private var rewardFeedback: CompanionRewardResult?

    private var visibleHabits: [Habit] {
        habits.filter { !deletingHabitIDs.contains($0.id) }
    }

    private var completedToday: Int {
        visibleHabits.filter { HabitStats.isCompletedToday(habit: $0) }.count
    }

    var body: some View {
        TabView {
            NavigationStack {
                TodayView(
                    habits: visibleHabits,
                    companion: primaryCompanion,
                    completedToday: completedToday,
                    openHabit: { selectedHabit = $0 },
                    completeHabit: startCheckIn,
                    skipHabit: skip,
                    deferHabit: deferHabit
                )
                .navigationDestination(item: $selectedHabit) { habit in
                    HabitDetailView(habit: habit)
                }
                .toolbar { primaryToolbar }
            }
            .tabItem { Label("Today", systemImage: "calendar") }

            NavigationStack {
                HabitLibraryView(
                    habits: visibleHabits,
                    openHabit: { selectedHabit = $0 },
                    completeHabit: startCheckIn,
                    requestDelete: { habitToDelete = $0 }
                )
                .navigationTitle("Habits")
                .navigationDestination(item: $selectedHabit) { habit in
                    HabitDetailView(habit: habit)
                }
                .toolbar { primaryToolbar }
            }
            .tabItem { Label("Habits", systemImage: "list.bullet.rectangle") }

            NavigationStack {
                InsightsView(habits: visibleHabits, journalEntries: journalEntries)
                    .navigationTitle("Insights")
                    .navigationBarTitleDisplayMode(.large)
            }
            .tabItem { Label("Insights", systemImage: "chart.line.uptrend.xyaxis") }

            NavigationStack {
                GardenView(
                    habits: visibleHabits,
                    companion: primaryCompanion,
                    rewardEvents: rewardEvents,
                    openStyleLab: { showingStyleLab = true },
                    equipItem: equip
                )
                    .navigationTitle("Garden")
                    .navigationBarTitleDisplayMode(.large)
            }
            .tabItem { Label("Garden", systemImage: "leaf.fill") }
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
        .onAppear {
            _ = ensurePrimaryCompanion()
        }
        .alert("Delete habit?", isPresented: deleteAlertBinding) {
            Button("Cancel", role: .cancel) { habitToDelete = nil }
            Button("Delete", role: .destructive) {
                if let habitToDelete {
                    beginDelete(habitToDelete)
                }
                habitToDelete = nil
            }
        } message: {
            Text("This removes the habit, its progress, and related journal entries.")
        }
        .overlay {
            if let rewardFeedback {
                CompanionRewardOverlay(result: rewardFeedback, companion: primaryCompanion) {
                    self.rewardFeedback = nil
                }
                .transition(reduceMotion ? .opacity : .scale(scale: 0.92).combined(with: .opacity))
                .zIndex(10)
            }
        }
    }

    @ToolbarContentBuilder
    private var primaryToolbar: some ToolbarContent {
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

    private var deleteAlertBinding: Binding<Bool> {
        Binding(
            get: { habitToDelete != nil },
            set: { isPresented in
                if !isPresented { habitToDelete = nil }
            }
        )
    }

    private var primaryCompanion: Companion {
        companions.first ?? Companion()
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
        habit.skippedDays = habit.skippedDays.removingSameDay(today)
        habit.deferredUntil = nil
        modelContext.insert(JournalEntry(habitID: habit.id, body: note))

        let companion = ensurePrimaryCompanion()
        let reward = GrowthCompanionService.reward(for: habit, allHabits: visibleHabits, companion: companion, today: today)
        let result = GrowthCompanionService.apply(reward, to: companion, habit: habit, habits: visibleHabits, today: today)
        modelContext.insert(
            RewardEvent(
                type: reward.isComebackBonus ? .recoveryBonus : .habitCompleted,
                habitID: habit.id,
                habitName: habit.name,
                xpAwarded: reward.xp,
                coinsAwarded: reward.coins,
                itemUnlockedId: result.unlockedItem?.id,
                message: result.message
            )
        )
        if result.didLevelUp {
            modelContext.insert(
                RewardEvent(
                    type: .levelUp,
                    xpAwarded: 0,
                    coinsAwarded: 0,
                    itemUnlockedId: result.unlockedItem?.id,
                    message: "\(companion.name) reached Level \(result.level)."
                )
            )
        }
        try? modelContext.save()

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            rewardFeedback = result
        }
    }

    private func ensurePrimaryCompanion() -> Companion {
        if let companion = companions.first {
            companion.mood = GrowthCompanionService.dailyMood(for: companion, habits: visibleHabits)
            return companion
        }

        let companion = Companion()
        modelContext.insert(companion)
        try? modelContext.save()
        return companion
    }

    private func equip(_ item: InventoryItem) {
        let companion = ensurePrimaryCompanion()
        switch item.type {
        case .petAccessory, .badge:
            companion.equippedCosmeticIds = [item.id]
        case .roomDecoration, .gardenPlant, .background:
            var ids = companion.equippedRoomItemIds.filter { $0 != item.id }
            ids.append(item.id)
            companion.equippedRoomItemIds = Array(ids.suffix(4))
        }
        companion.updatedAt = .now
        try? modelContext.save()
    }

    private func skip(_ habit: Habit) {
        let today = Date.now.startOfDayLocal
        guard !habit.completedDays.containsSameDay(today) else { return }
        if !habit.skippedDays.containsSameDay(today) {
            habit.skippedDays.append(today)
        }
        habit.deferredUntil = nil
        try? modelContext.save()
    }

    private func deferHabit(_ habit: Habit) {
        habit.deferredUntil = Calendar.current.date(byAdding: .minute, value: 30, to: .now)
        habit.skippedDays = habit.skippedDays.removingSameDay(.now)
        try? modelContext.save()
    }

    private func beginDelete(_ habit: Habit) {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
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

private struct TodayView: View {
    let habits: [Habit]
    let companion: Companion
    let completedToday: Int
    let openHabit: (Habit) -> Void
    let completeHabit: (Habit) -> Void
    let skipHabit: (Habit) -> Void
    let deferHabit: (Habit) -> Void

    private var sortedHabits: [Habit] {
        habits.sorted { lhs, rhs in
            if lhs.isKeystone != rhs.isKeystone { return lhs.isKeystone && !rhs.isKeystone }
            return lhs.scheduledMinutes < rhs.scheduledMinutes
        }
    }

    private var nextHabit: Habit? {
        sortedHabits.first { $0.todayState != .done && $0.todayState != .skipped } ?? sortedHabits.first
    }

    var body: some View {
        List {
            Section {
                DailyCareHero(completed: completedToday, total: habits.count, habits: habits, companion: companion, nextHabit: nextHabit)
                    .listRowInsets(EdgeInsets(top: 14, leading: 16, bottom: 8, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            if habits.isEmpty {
                Section {
                    EmptyHabitsView()
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 16, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            } else {
                if let nextHabit {
                    Section("Next tiny win") {
                        NextHabitCard(
                            habit: nextHabit,
                            openHabit: { openHabit(nextHabit) },
                            completeHabit: { completeHabit(nextHabit) },
                            deferHabit: { deferHabit(nextHabit) }
                        )
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                    .textCase(nil)
                }

                RecoverySuggestionView(habits: habits, completedToday: completedToday)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                ForEach(TimelinePeriod.allCases) { period in
                    let periodHabits = sortedHabits.filter { period.contains($0) }
                    if !periodHabits.isEmpty {
                        Section(period.title) {
                            ForEach(periodHabits) { habit in
                                HabitTimelineCard(
                                    habit: habit,
                                    openHabit: { openHabit(habit) },
                                    completeHabit: { completeHabit(habit) },
                                    skipHabit: { skipHabit(habit) },
                                    deferHabit: { deferHabit(habit) }
                                )
                                .listRowInsets(EdgeInsets(top: 7, leading: 16, bottom: 7, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        }
                        .textCase(nil)
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppBackground())
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct HabitLibraryView: View {
    let habits: [Habit]
    let openHabit: (Habit) -> Void
    let completeHabit: (Habit) -> Void
    let requestDelete: (Habit) -> Void

    var body: some View {
        List {
            if habits.isEmpty {
                Section {
                    EmptyHabitsView()
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 16, trailing: 16))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            } else {
                ForEach(habits.sorted { $0.scheduledMinutes < $1.scheduledMinutes }) { habit in
                    HabitCard(habit: habit, onOpen: { openHabit(habit) }) {
                        completeHabit(habit)
                    }
                    .listRowInsets(EdgeInsets(top: 7, leading: 16, bottom: 7, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            requestDelete(habit)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .accessibilityLabel("Delete \(habit.name)")
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppBackground())
    }
}

private struct DailyCareHero: View {
    let completed: Int
    let total: Int
    let habits: [Habit]
    let companion: Companion
    let nextHabit: Habit?
    @State private var activityRange: ActivityRange = .month

    private var progress: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }

    private var momentumScore: Int {
        guard total > 0 else { return 72 }
        let completion = progress * 60
        let keystoneBonus = habits.contains { $0.isKeystone && HabitStats.isCompletedToday(habit: $0) } ? 18 : 0
        let overloadPenalty = max(0, total - 5) * 3
        let skippedPenalty = habits.filter { $0.skippedDays.containsSameDay(.now) }.count * 4
        return min(100, max(12, Int(34 + completion) + keystoneBonus - overloadPenalty - skippedPenalty))
    }

    private var featuredPet: PetCharacter {
        PetCatalog.pet(for: nextHabit?.petID ?? PetCatalog.pets[0].id)
    }

    private var featuredTheme: HabitTheme {
        PetCatalog.theme(for: nextHabit?.themeID ?? PetCatalog.themes[0].id)
    }

    private var nextUnlock: InventoryItem? {
        CompanionInventory.nextUnlock(for: companion, habits: habits)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image("AppLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 34, height: 34)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                        Text(Date.now.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                    }

                    Text("\(companion.name) is growing")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(.primary)

                    Text("\(companion.name) \(companion.mood.line)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                PetAvatarView(
                    pet: featuredPet,
                    theme: featuredTheme,
                    size: 112,
                    mood: progress >= 1 ? .happy : .excited
                )
            }

            HStack(spacing: 12) {
                MetricTile(value: "\(Int(progress * 100))%", label: "Today", icon: "checkmark.circle.fill", tint: .green)
                MetricTile(value: "\(companion.level)", label: "Level", icon: "sparkles", tint: featuredTheme.tint)
                MetricTile(value: "\(companion.coins)", label: "Coins", icon: "seal.fill", tint: .orange)
            }

            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text("\(companion.xp) / \(companion.xpToNextLevel) energy")
                        .font(.caption.weight(.bold))
                    Spacer()
                    Text(nextUnlock.map { "Next: \($0.name)" } ?? "All starter rewards unlocked")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                ProgressView(value: Double(companion.xp), total: Double(companion.xpToNextLevel))
                    .tint(featuredTheme.tint)
            }

            FarmProgressScene(progress: progress, theme: featuredTheme, pet: featuredPet)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Consistency")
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
                colors: [Color(.systemBackground), featuredTheme.background.opacity(0.9), Color.green.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.55), lineWidth: 1)
        }
        .shadow(color: featuredTheme.tint.opacity(0.14), radius: 28, y: 14)
    }
}

private struct NextHabitCard: View {
    let habit: Habit
    let openHabit: () -> Void
    let completeHabit: () -> Void
    let deferHabit: () -> Void

    var body: some View {
        let theme = PetCatalog.theme(for: habit.themeID)
        let pet = PetCatalog.pet(for: habit.petID)
        let state = habit.todayState

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                PetAvatarView(pet: pet, theme: theme, size: 76, mood: state == .done ? .happy : .excited)

                VStack(alignment: .leading, spacing: 6) {
                    Label(state.displayText(for: habit), systemImage: state.symbol)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(state.tint)

                    Text(habit.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)

                    Text("\(habit.timeLabel) · \(habit.durationMinutes) min")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Button(action: completeHabit) {
                    Label(state == .done ? "Done Today" : "Write Check-In", systemImage: state == .done ? "checkmark.circle.fill" : "square.and.pencil")
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .tint(state == .done ? .green : theme.tint)

                Button(action: deferHabit) {
                    Image(systemName: "clock.arrow.circlepath")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Defer \(habit.name) by 30 minutes")

                Button(action: openHabit) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Open \(habit.name)")
            }
        }
        .padding(16)
        .background(theme.background.opacity(0.82), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(theme.tint.opacity(0.22), lineWidth: 1)
        }
    }
}

private struct HabitTimelineCard: View {
    @Bindable var habit: Habit
    let openHabit: () -> Void
    let completeHabit: () -> Void
    let skipHabit: () -> Void
    let deferHabit: () -> Void

    var body: some View {
        let pet = PetCatalog.pet(for: habit.petID)
        let theme = PetCatalog.theme(for: habit.themeID)
        let state = habit.todayState

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                VStack(spacing: 5) {
                    Text(habit.timeLabel)
                        .font(.caption.weight(.bold))
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(state.tint.opacity(0.22))
                        .frame(width: 6, height: 48)
                }
                .foregroundStyle(.secondary)
                .frame(width: 58)

                PetAvatarView(pet: pet, theme: theme, size: 64, mood: state == .done ? .happy : .idle)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(habit.name)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        if habit.isKeystone {
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .accessibilityLabel("Keystone habit")
                        }
                    }

                    Label(state.displayText(for: habit), systemImage: state.symbol)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text("\(habit.durationMinutes) min · \(PetCatalog.growthStage(for: HabitStats.currentStreak(habit: habit)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                Button(action: completeHabit) {
                    Image(systemName: state == .done ? "checkmark.circle.fill" : "square.and.pencil")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(state == .done ? Color.green : theme.tint, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(state == .done ? "Mark \(habit.name) not done today" : "Write journal and complete \(habit.name)")
            }

            if state != .done {
                HStack(spacing: 10) {
                    Button(action: deferHabit) {
                        Label("Defer", systemImage: "clock")
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 38)
                    }
                    .buttonStyle(.bordered)

                    Button(action: skipHabit) {
                        Label("Skip gently", systemImage: "moon.zzz")
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 38)
                    }
                    .buttonStyle(.bordered)
                }
                .font(.subheadline.weight(.semibold))
            }
        }
        .padding(14)
        .background(Color(.systemBackground).opacity(0.94), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(state.tint.opacity(0.16), lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onTapGesture(perform: openHabit)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(habit.name), \(state.displayText(for: habit)), scheduled \(habit.timeLabel), \(habit.durationMinutes) minutes")
    }
}

private struct RecoverySuggestionView: View {
    let habits: [Habit]
    let completedToday: Int

    private var recommendation: (title: String, body: String, icon: String, tint: Color) {
        let remaining = habits.count - completedToday
        let keystoneLeft = habits.filter { $0.isKeystone && !HabitStats.isCompletedToday(habit: $0) }.count
        if habits.isEmpty {
            return ("Start light", "One habit is enough to begin building trust with yourself.", "sparkle", .green)
        }
        if remaining == 0 {
            return ("Protected", "Today is complete. Let the garden rest now.", "checkmark.seal.fill", .green)
        }
        if habits.count >= 6 && keystoneLeft > 0 {
            return ("Keep today light", "Complete your \(keystoneLeft) keystone habit\(keystoneLeft == 1 ? "" : "s") first, then stop if the day is full.", "star.fill", .orange)
        }
        if remaining >= 3 {
            return ("Protect the routine", "Pick one easy win now and defer anything that feels heavy.", "heart.text.square.fill", .blue)
        }
        return ("One small win is enough", "You only need \(remaining) more gentle check-in\(remaining == 1 ? "" : "s") today.", "leaf.fill", .green)
    }

    var body: some View {
        let item = recommendation
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.headline)
                Text(item.body)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: item.icon)
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(item.tint, in: Circle())
        }
        .padding(14)
        .background(Color(.systemBackground).opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(item.tint.opacity(0.14), lineWidth: 1)
        }
    }
}

private struct InsightsView: View {
    let habits: [Habit]
    let journalEntries: [JournalEntry]
    @State private var activityRange: ActivityRange = .quarter

    private var bestHabit: Habit? {
        habits.max { HabitStats.totalCompletions(habit: $0) < HabitStats.totalCompletions(habit: $1) }
    }

    private var hardestHabit: Habit? {
        habits.filter { HabitStats.totalCompletions(habit: $0) > 0 }
            .min { HabitStats.currentStreak(habit: $0) < HabitStats.currentStreak(habit: $1) }
    }

    private var overloaded: Bool {
        habits.count >= 6 || habits.reduce(0) { $0 + $1.durationMinutes } > 90
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Weekly signal")
                            .font(.headline)
                        Spacer()
                        Text("\(habits.filter { HabitStats.isCompletedToday(habit: $0) }.count)/\(habits.count) today")
                            .font(.caption.weight(.bold))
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
                .padding(16)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .listRowInsets(EdgeInsets(top: 14, leading: 16, bottom: 8, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)

            Section("Recommendations") {
                InsightCard(
                    title: "Best next action",
                    recommendation: nextActionText,
                    icon: "scope",
                    tint: .blue
                )
                InsightCard(
                    title: "Strongest habit",
                    recommendation: bestHabit.map { "\($0.name) has the most proof. Keep it at \($0.timeLabel) and attach one new habit after it." } ?? "Create one small habit so the app can learn what works.",
                    icon: "crown.fill",
                    tint: .orange
                )
                InsightCard(
                    title: overloaded ? "Overload warning" : "Load looks kind",
                    recommendation: overloaded ? "Today has \(habits.count) habits or more than 90 minutes planned. Move two non-keystone habits later." : "Your plan is light enough to repeat. Protect that before adding more.",
                    icon: overloaded ? "exclamationmark.triangle.fill" : "checkmark.seal.fill",
                    tint: overloaded ? .orange : .green
                )
                InsightCard(
                    title: "Journal signal",
                    recommendation: journalEntries.isEmpty ? "Write one sentence when you complete a habit. Progress is easier to trust when you can see what actually happened." : "You have \(journalEntries.count) journal notes. Review them before changing the habit, not after quitting it.",
                    icon: "book.closed.fill",
                    tint: .purple
                )
            }
            .textCase(nil)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppBackground())
    }

    private var nextActionText: String {
        if let keystone = habits.first(where: { $0.isKeystone && !HabitStats.isCompletedToday(habit: $0) }) {
            return "Do \(keystone.name) first. It is marked as a keystone, so finishing it protects the routine."
        }
        if let hardestHabit {
            return "Make \(hardestHabit.name) easier: reduce it to \(max(2, hardestHabit.durationMinutes / 2)) minutes for the next check-in."
        }
        return "Add one habit with a clear time and a 10-minute duration."
    }
}

private struct GardenView: View {
    let habits: [Habit]
    let companion: Companion
    let rewardEvents: [RewardEvent]
    let openStyleLab: () -> Void
    let equipItem: (InventoryItem) -> Void

    private var unlockedItems: [InventoryItem] {
        CompanionInventory.unlockedItems(for: companion, habits: habits)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                CompanionDetailCard(companion: companion, habits: habits)

                InventorySection(
                    companion: companion,
                    habits: habits,
                    equipItem: equipItem
                )

                RewardEventsSection(events: rewardEvents)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
                    ForEach(habits) { habit in
                        GardenPetTile(habit: habit)
                    }
                }

                Button(action: openStyleLab) {
                    Label("Open Style Lab", systemImage: "camera.filters")
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .background(AppBackground())
    }
}

private struct CompanionDetailCard: View {
    let companion: Companion
    let habits: [Habit]

    private var pet: PetCharacter {
        PetCatalog.pets[min(PetCatalog.pets.count - 1, max(0, companion.growthStage - 1))]
    }

    private var theme: HabitTheme {
        PetCatalog.themes[min(PetCatalog.themes.count - 1, max(0, companion.growthStage - 1))]
    }

    private var nextUnlock: InventoryItem? {
        CompanionInventory.nextUnlock(for: companion, habits: habits)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 18) {
                PetAvatarView(pet: pet, theme: theme, size: 138, mood: companion.mood.petMood)

                VStack(alignment: .leading, spacing: 8) {
                    Text(companion.name)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))

                    Text("Level \(companion.level) · Stage \(companion.growthStage)")
                        .font(.headline)
                        .foregroundStyle(theme.tint)

                    Text("\(companion.name) \(companion.mood.line)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(companion.xp) / \(companion.xpToNextLevel) energy")
                        .font(.caption.weight(.bold))
                    Spacer()
                    Text("\(companion.coins) cosmetic coins")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }

                ProgressView(value: Double(companion.xp), total: Double(companion.xpToNextLevel))
                    .tint(theme.tint)

                Text(nextUnlock.map { "Next unlock: \($0.name). \(CompanionInventory.unlockCopy(for: $0))." } ?? "All starter rewards unlocked.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color(.systemBackground), theme.background.opacity(0.86)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(theme.tint.opacity(0.14), lineWidth: 1)
        }
    }
}

private struct InventorySection: View {
    let companion: Companion
    let habits: [Habit]
    let equipItem: (InventoryItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Rewards")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 12)], spacing: 12) {
                ForEach(CompanionInventory.items) { item in
                    InventoryItemCard(
                        item: item,
                        isUnlocked: CompanionInventory.isUnlocked(item, companion: companion, habits: habits),
                        isEquipped: companion.equippedCosmeticIds.contains(item.id) || companion.equippedRoomItemIds.contains(item.id),
                        equipItem: { equipItem(item) }
                    )
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground).opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct InventoryItemCard: View {
    let item: InventoryItem
    let isUnlocked: Bool
    let isEquipped: Bool
    let equipItem: () -> Void

    var body: some View {
        Button {
            if isUnlocked {
                equipItem()
            }
        } label: {
            VStack(alignment: .leading, spacing: 9) {
                Image(systemName: isUnlocked ? item.symbolName : "lock.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(isUnlocked ? .green : .secondary)
                    .frame(width: 44, height: 44)
                    .background(Color(.secondarySystemGroupedBackground), in: Circle())

                Text(item.name)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)

                Text(isUnlocked ? item.description : CompanionInventory.unlockCopy(for: item))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                if isEquipped {
                    Label("Equipped", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.green)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .opacity(isUnlocked ? 1 : 0.62)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isUnlocked ? "\(item.name), unlocked" : "\(item.name), locked, \(CompanionInventory.unlockCopy(for: item))")
    }
}

private struct RewardEventsSection: View {
    let events: [RewardEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent growth")
                .font(.headline)

            if events.isEmpty {
                Text("Complete a habit to turn effort into energy.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(events.prefix(5)) { event in
                    HStack(spacing: 12) {
                        Image(systemName: event.type == .levelUp ? "sparkles" : "bolt.heart.fill")
                            .foregroundStyle(event.type == .levelUp ? .orange : .green)
                            .frame(width: 34, height: 34)
                            .background(Color(.secondarySystemGroupedBackground), in: Circle())

                        VStack(alignment: .leading, spacing: 3) {
                            Text(event.message)
                                .font(.subheadline.weight(.semibold))

                            Text(event.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if event.xpAwarded > 0 {
                            Text("+\(event.xpAwarded)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.green)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground).opacity(0.92), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct GardenPetTile: View {
    let habit: Habit

    var body: some View {
        let pet = PetCatalog.pet(for: habit.petID)
        let theme = PetCatalog.theme(for: habit.themeID)
        let streak = HabitStats.currentStreak(habit: habit)

        VStack(spacing: 10) {
            PetAvatarView(pet: pet, theme: theme, size: 92, mood: HabitStats.isCompletedToday(habit: habit) ? .happy : .idle)
            Text(pet.name)
                .font(.headline)
            Text("\(PetCatalog.growthStage(for: streak)) · \(streak) days")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(theme.background.opacity(0.82), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct InsightCard: View {
    let title: String
    let recommendation: String
    let icon: String
    let tint: Color

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.headline)
                Text(recommendation)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: icon)
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(tint, in: Circle())
        }
        .padding(.vertical, 6)
    }
}

private struct MetricTile: View {
    let value: String
    let label: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(tint)
            Text(value)
                .font(.headline.weight(.bold))
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.systemBackground).opacity(0.74), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct FarmProgressScene: View {
    let progress: Double
    let theme: HabitTheme
    let pet: PetCharacter

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [theme.tint.opacity(0.16), Color.cyan.opacity(0.12), Color.green.opacity(0.14)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            HStack(alignment: .bottom, spacing: 12) {
                ForEach(0..<5, id: \.self) { index in
                    VStack(spacing: 3) {
                        Image(systemName: progress > Double(index) / 5.0 ? "leaf.fill" : "leaf")
                            .font(.system(size: 16 + CGFloat(index % 2) * 4, weight: .bold))
                            .foregroundStyle(progress > Double(index) / 5.0 ? .green : .secondary.opacity(0.35))
                            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -8 : 8))

                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(theme.tint.opacity(0.22))
                            .frame(width: 30, height: 8)
                    }
                }

                Spacer()

                Text(pet.name)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(theme.tint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.white.opacity(0.72), in: Capsule())
            }
            .padding(14)
        }
        .frame(height: 92)
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(.white.opacity(0.55), lineWidth: 1)
        }
    }
}

private struct HabitCard: View {
    @Bindable var habit: Habit
    let onOpen: () -> Void
    let onToggleToday: () -> Void

    var body: some View {
        let pet = PetCatalog.pet(for: habit.petID)
        let theme = PetCatalog.theme(for: habit.themeID)
        let state = habit.todayState
        let streak = HabitStats.currentStreak(habit: habit)
        let total = HabitStats.totalCompletions(habit: habit)
        let progress = PetCatalog.progressToNextStage(for: streak)

        HStack(spacing: 14) {
            PetAvatarView(pet: pet, theme: theme, size: 86, mood: state == .done ? .happy : .idle)

            VStack(alignment: .leading, spacing: 8) {
                Text(habit.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Label(state.displayText(for: habit), systemImage: state.symbol)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                ProgressView(value: progress)
                    .tint(theme.tint)

                Text("\(habit.timeLabel) · \(streak)-day streak · \(total) total")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button(action: onToggleToday) {
                Image(systemName: state == .done ? "checkmark.circle.fill" : "pencil.circle.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(state == .done ? Color.green : theme.tint, in: Circle())
                    .shadow(color: (state == .done ? Color.green : theme.tint).opacity(0.26), radius: 10, y: 5)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(state == .done ? "Mark not done today" : "Write journal and complete")
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [Color(.systemBackground), theme.background.opacity(0.72)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(state.tint.opacity(0.2), lineWidth: 1)
        }
        .shadow(color: theme.tint.opacity(0.13), radius: 22, y: 10)
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onTapGesture(perform: onOpen)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(habit.name), \(state.displayText(for: habit)), \(habit.timeLabel)")
    }
}

private struct CompanionRewardOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let result: CompanionRewardResult
    let companion: Companion
    let dismiss: () -> Void
    @State private var animate = false

    private var pet: PetCharacter {
        PetCatalog.pets[min(PetCatalog.pets.count - 1, max(0, companion.growthStage - 1))]
    }

    private var theme: HabitTheme {
        PetCatalog.themes[min(PetCatalog.themes.count - 1, max(0, companion.growthStage - 1))]
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss)

            VStack(spacing: 14) {
                ZStack {
                    ForEach(0..<8, id: \.self) { index in
                        Image(systemName: index.isMultiple(of: 2) ? "sparkle" : "leaf.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(index.isMultiple(of: 2) ? theme.tint : Color.green)
                            .offset(
                                x: animate && !reduceMotion ? cos(Double(index) * .pi / 4) * 82 : 0,
                                y: animate && !reduceMotion ? sin(Double(index) * .pi / 4) * 58 : 0
                            )
                            .opacity(animate ? 0.15 : 1)
                    }

                    PetAvatarView(pet: pet, theme: theme, size: 132, mood: .happy)
                        .scaleEffect(animate && !reduceMotion ? 1.05 : 1)
                }
                .frame(height: 150)

                Text(result.didLevelUp ? "\(companion.name) reached Level \(result.level)" : "Small win logged")
                    .font(.title3.weight(.bold))

                Text(result.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 10) {
                    Label("+\(result.xpAwarded) Energy", systemImage: "bolt.fill")
                    Label("+\(result.coinsAwarded) Coins", systemImage: "seal.fill")
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(theme.tint)

                ProgressView(value: Double(result.xp), total: Double(result.xpToNextLevel))
                    .tint(theme.tint)

                if let unlockedItem = result.unlockedItem {
                    Label("Unlocked: \(unlockedItem.name)", systemImage: unlockedItem.symbolName)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.green)
                }
            }
            .padding(24)
            .frame(maxWidth: 310)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(.white.opacity(0.6), lineWidth: 1)
            }
            .shadow(color: theme.tint.opacity(0.22), radius: 30, y: 16)
        }
        .onAppear {
            withAnimation(reduceMotion ? .linear(duration: 0.1) : .spring(response: 0.45, dampingFraction: 0.72)) {
                animate = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                dismiss()
            }
        }
    }
}

private struct EmptyHabitsView: View {
    var body: some View {
        VStack(spacing: 16) {
            PetAvatarView(pet: PetCatalog.pets[0], theme: PetCatalog.themes[0], size: 92, mood: .happy)

            VStack(spacing: 6) {
                Text("Start with one small habit today")
                    .font(.headline)

                Text("Add a companion, set a tiny duration, and let the first check-in teach the app what works.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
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
            colors: [Color(.systemGroupedBackground), Color.green.opacity(0.06), Color.cyan.opacity(0.04), Color(.systemGroupedBackground)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

private enum TimelinePeriod: String, CaseIterable, Identifiable {
    case morning
    case afternoon
    case evening
    case flexible

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: "Morning"
        case .afternoon: "Afternoon"
        case .evening: "Evening"
        case .flexible: "Flexible today"
        }
    }

    func contains(_ habit: Habit) -> Bool {
        switch self {
        case .morning:
            habit.reminderHour < 12
        case .afternoon:
            (12..<17).contains(habit.reminderHour)
        case .evening:
            habit.reminderHour >= 17
        case .flexible:
            habit.overdueMinutes == 0
        }
    }
}

private enum HabitTodayState: Equatable {
    case upcoming
    case active
    case done
    case skipped
    case deferred

    var symbol: String {
        switch self {
        case .upcoming: "circle"
        case .active: "bolt.circle.fill"
        case .done: "checkmark.circle.fill"
        case .skipped: "moon.zzz.fill"
        case .deferred: "clock.fill"
        }
    }

    var tint: Color {
        switch self {
        case .upcoming: .secondary
        case .active: .blue
        case .done: .green
        case .skipped: .gray
        case .deferred: .orange
        }
    }

    func displayText(for habit: Habit) -> String {
        switch self {
        case .upcoming:
            "Upcoming"
        case .active:
            "Ready now"
        case .done:
            "Done today"
        case .skipped:
            "Skipped gently"
        case .deferred:
            habit.deferredUntil.map { "Deferred to \($0.formatted(date: .omitted, time: .shortened))" } ?? "Deferred"
        }
    }
}

private extension Habit {
    var scheduledMinutes: Int {
        reminderHour * 60 + reminderMinute
    }

    var timeLabel: String {
        Calendar.current.date(bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: .now)?
            .formatted(date: .omitted, time: .shortened) ?? "Flexible"
    }

    var todayState: HabitTodayState {
        let now = Date.now
        let today = now.startOfDayLocal
        if completedDays.containsSameDay(today) { return .done }
        if skippedDays.containsSameDay(today) { return .skipped }
        if let deferredUntil, Calendar.current.isDate(deferredUntil, inSameDayAs: now), deferredUntil > now {
            return .deferred
        }
        guard let scheduled = Calendar.current.date(bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: now) else {
            return .upcoming
        }
        let activeEnd = Calendar.current.date(byAdding: .minute, value: max(durationMinutes, overdueMinutes), to: scheduled) ?? scheduled
        if now >= scheduled && now <= activeEnd { return .active }
        return now < scheduled ? .upcoming : .active
    }
}
