//
//  EditHabitView.swift
//  HabitTracker
//

import SwiftUI
import SwiftData

struct EditHabitView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var habit: Habit

    @State private var name: String
    @State private var selectedPetID: String
    @State private var selectedThemeID: String
    @State private var selectedMode: PetMode
    @State private var reminderTime: Date
    @State private var overdueMinutes: Int
    @State private var durationMinutes: Int
    @State private var isKeystone: Bool

    init(habit: Habit) {
        self.habit = habit
        _name = State(initialValue: habit.name)
        _selectedPetID = State(initialValue: habit.petID)
        _selectedThemeID = State(initialValue: habit.themeID)
        _selectedMode = State(initialValue: PetMode(rawValue: habit.petMode) ?? .habit)
        _reminderTime = State(initialValue: EditHabitView.reminderDate(hour: habit.reminderHour, minute: habit.reminderMinute))
        _overdueMinutes = State(initialValue: habit.overdueMinutes)
        _durationMinutes = State(initialValue: habit.durationMinutes)
        _isKeystone = State(initialValue: habit.isKeystone)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    habitNameSection
                    companionModeSection
                    companionPickerSection
                    colorSection
                    reminderSection

                    Button {
                        save()
                    } label: {
                        Label("Save Changes", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(trimmedName.isEmpty)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Edit Habit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Spacer()
                PetAvatarView(pet: selectedPet, theme: selectedTheme, size: 124, mood: .excited)
                Spacer()
            }

            Text("Tune this habit")
                .font(.largeTitle.weight(.bold))

            Text("Adjust the task, companion, color, and reminder without losing your streak or journal history.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var habitNameSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Habit")
                .font(.headline)

            TextField("Drink water", text: $name)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.done)
                .textFieldStyle(.roundedBorder)
                .onChange(of: name) { _, newValue in
                    if newValue.count > 60 {
                        name = String(newValue.prefix(60))
                    }
                }
        }
    }

    private var companionModeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Companion style")
                .font(.headline)

            Picker("Companion style", selection: $selectedMode) {
                ForEach(PetMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            Text(selectedMode.description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color(.secondarySystemGroupedBackground), Color(.systemBackground)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
    }

    private var companionPickerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Choose companion")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
                ForEach(PetCatalog.pets) { pet in
                    PetChoiceButton(
                        pet: pet,
                        theme: selectedTheme,
                        mood: selectedPetID == pet.id ? .happy : .idle,
                        isSelected: selectedPetID == pet.id
                    ) {
                        selectedPetID = pet.id
                    }
                }
            }
        }
    }

    private var colorSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Color")
                .font(.headline)

            HStack(spacing: 10) {
                ForEach(PetCatalog.themes) { theme in
                    Button {
                        selectedThemeID = theme.id
                    } label: {
                        Circle()
                            .fill(theme.tint)
                            .frame(width: 34, height: 34)
                            .overlay {
                                if selectedThemeID == theme.id {
                                    Image(systemName: "checkmark")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.white)
                                }
                            }
                    }
                    .accessibilityLabel(theme.name)
                }
            }
        }
    }

    private var reminderSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Reminder")
                .font(.headline)

            DatePicker("Daily time", selection: $reminderTime, displayedComponents: .hourAndMinute)

            Stepper(value: $overdueMinutes, in: 0...360, step: 15) {
                Text("Overdue after \(overdueMinutes) min")
            }

            Stepper(value: $durationMinutes, in: 2...180, step: 5) {
                Text("Estimated duration \(durationMinutes) min")
            }

            Toggle("Keystone habit", isOn: $isKeystone)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var selectedTheme: HabitTheme {
        PetCatalog.theme(for: selectedThemeID)
    }

    private var selectedPet: PetCharacter {
        PetCatalog.pet(for: selectedPetID)
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }

        let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        habit.name = trimmedName
        habit.petID = selectedPetID
        habit.themeID = selectedThemeID
        habit.petMode = selectedMode.rawValue
        habit.reminderHour = comps.hour ?? habit.reminderHour
        habit.reminderMinute = comps.minute ?? habit.reminderMinute
        habit.overdueMinutes = overdueMinutes
        habit.durationMinutes = durationMinutes
        habit.isKeystone = isKeystone
        try? modelContext.save()
        dismiss()
    }

    private static func reminderDate(hour: Int, minute: Int) -> Date {
        Calendar.current.date(
            bySettingHour: hour,
            minute: minute,
            second: 0,
            of: .now
        ) ?? .now
    }
}
