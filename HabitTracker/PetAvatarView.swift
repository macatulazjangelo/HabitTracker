//
//  PetAvatarView.swift
//  HabitTracker
//
//  Created by Codex on 5/22/26.
//

import SwiftUI

struct PetAvatarView: View {
    let pet: PetCharacter
    let theme: HabitTheme
    var size: CGFloat = 72
    var mood: PetMood = .idle

    @State private var isAwake = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: max(8, size * 0.14), style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            theme.background,
                            Color(.systemBackground).opacity(0.84)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: max(8, size * 0.14), style: .continuous)
                        .stroke(.white.opacity(0.55), lineWidth: 1)
                }
                .shadow(color: theme.tint.opacity(0.16), radius: size * 0.16, y: size * 0.08)

            Circle()
                .fill(theme.tint.opacity(0.12))
                .frame(width: size * 0.68, height: size * 0.68)
                .scaleEffect(isAwake ? 1.08 : 0.92)
                .opacity(isAwake ? 0.72 : 0.42)

            PixelPetSpriteView(kind: pet.pixelKind, theme: theme, size: size * 0.76, mood: mood)
                .rotationEffect(.degrees(isAwake ? mood.activeRotation * 0.25 : mood.restRotation * 0.25))

            if mood == .excited {
                Image(systemName: "sparkle")
                    .font(.system(size: size * 0.18, weight: .semibold))
                    .foregroundStyle(theme.tint)
                    .offset(x: size * 0.28, y: -size * 0.3)
                    .scaleEffect(isAwake ? 1.2 : 0.75)
                    .opacity(isAwake ? 1 : 0.35)
            }
        }
        .frame(width: size, height: size)
        .onAppear { isAwake = true }
    }
}

enum PetMood {
    case idle
    case happy
    case excited

    var activeScale: CGFloat {
        switch self {
        case .idle: 1.04
        case .happy: 1.1
        case .excited: 1.16
        }
    }

    var activeRotation: Double {
        switch self {
        case .idle: 2
        case .happy: 5
        case .excited: 8
        }
    }

    var restRotation: Double {
        switch self {
        case .idle: -2
        case .happy: -5
        case .excited: -8
        }
    }

    var lift: CGFloat {
        switch self {
        case .idle: 0.02
        case .happy: 0.05
        case .excited: 0.08
        }
    }

    var duration: Double {
        switch self {
        case .idle: 1.9
        case .happy: 1.25
        case .excited: 0.85
        }
    }
}
