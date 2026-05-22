//
//  AddHabitView.swift
//  HabitTracker
//
//  Created by Zj Angelo on 2/3/26.
//

import SwiftUI
import SwiftData

struct AddHabitView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name: String = ""
    @State private var selectedPetID = PetCatalog.pets[0].id
    @State private var selectedThemeID = PetCatalog.themes[0].id
    @State private var selectedMode: PetMode = .habit
    @State private var reminderTime = Date.now
    @State private var durationMinutes = 10
    @State private var isKeystone = false

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Spacer()
                            PetAvatarView(pet: selectedPet, theme: selectedTheme, size: 124, mood: .excited)
                            Spacer()
                        }

                        Text("New habit")
                            .font(.largeTitle.weight(.bold))

                        Text("Pair the habit with a companion so each check-in feels like care, not admin.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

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

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Today planning")
                            .font(.headline)

                        DatePicker("Usual time", selection: $reminderTime, displayedComponents: .hourAndMinute)

                        Stepper(value: $durationMinutes, in: 2...180, step: 5) {
                            Text("\(durationMinutes) min")
                        }

                        Toggle("Keystone habit", isOn: $isKeystone)

                        Text("Keystone habits are the tiny wins the app recommends on overloaded days.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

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

                    Button {
                        save()
                    } label: {
                        Label("Create Habit", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(trimmedName.isEmpty)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var selectedTheme: HabitTheme {
        PetCatalog.theme(for: selectedThemeID)
    }

    private var selectedPet: PetCharacter {
        PetCatalog.pet(for: selectedPetID)
    }

    private func save() {
        guard !trimmedName.isEmpty else { return }

        let habit = Habit(
            name: trimmedName,
            reminderHour: Calendar.current.component(.hour, from: reminderTime),
            reminderMinute: Calendar.current.component(.minute, from: reminderTime),
            durationMinutes: durationMinutes,
            isKeystone: isKeystone,
            petID: selectedPetID,
            petMode: selectedMode.rawValue,
            themeID: selectedThemeID
        )
        modelContext.insert(habit)
        try? modelContext.save()
        dismiss()
    }
}

struct PetChoiceButton: View {
    let pet: PetCharacter
    let theme: HabitTheme
    let mood: PetMood
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            VStack(spacing: 8) {
                PetAvatarView(pet: pet, theme: theme, size: 62, mood: mood)

                VStack(spacing: 2) {
                    Text(pet.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)

                    Text(pet.personality)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .padding(8)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(isSelected ? theme.tint : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
    }
}
