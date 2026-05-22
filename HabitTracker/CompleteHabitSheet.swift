//
//  CompleteHabitSheet.swift
//  HabitTracker
//
//  Created by Codex on 5/22/26.
//

import SwiftUI

struct CompleteHabitSheet: View {
    let habit: Habit
    let complete: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var journalText = ""

    private var trimmedText: String {
        journalText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        let pet = PetCatalog.pet(for: habit.petID)
        let theme = PetCatalog.theme(for: habit.themeID)

        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    PetAvatarView(pet: pet, theme: theme, size: 132, mood: .excited)

                    VStack(spacing: 6) {
                        Text("Check in")
                            .font(.largeTitle.weight(.bold))

                        Text("Tell \(pet.name) what you did before this habit is marked complete.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text(habit.name)
                            .font(.headline)

                        TextEditor(text: $journalText)
                            .frame(minHeight: 150)
                            .padding(10)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(alignment: .topLeading) {
                                if journalText.isEmpty {
                                    Text("e.g. Walked for 20 minutes after lunch")
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 18)
                                        .allowsHitTesting(false)
                                }
                            }
                            .onChange(of: journalText) { _, newValue in
                                if newValue.count > 600 {
                                    journalText = String(newValue.prefix(600))
                                }
                            }
                    }

                    Button {
                        complete(trimmedText)
                        dismiss()
                    } label: {
                        Label("Save and Complete", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.tint)
                    .disabled(trimmedText.isEmpty)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
