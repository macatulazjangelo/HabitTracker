//
//  PixelPetSpriteView.swift
//  HabitTracker
//
//  Created by Codex on 5/22/26.
//

import SwiftUI

enum PixelPetKind: String, CaseIterable {
    case sprout
    case ember
    case drop
    case spark
    case luna
    case pippin
}

struct PixelPetSpriteView: View {
    let kind: PixelPetKind
    let theme: HabitTheme
    var size: CGFloat = 72
    var mood: PetMood = .idle

    @State private var isAwake = false

    var body: some View {
        Canvas { context, canvasSize in
            let scale = min(canvasSize.width, canvasSize.height) / 16
            let sprite = PixelPetSprite.sprite(for: kind, tint: theme.tint)
            let bounce = isAwake ? mood.pixelLift : 0

            for pixel in sprite {
                let rect = CGRect(
                    x: CGFloat(pixel.x) * scale,
                    y: (CGFloat(pixel.y) - bounce) * scale,
                    width: scale,
                    height: scale
                )
                context.fill(Path(rect), with: .color(pixel.color))
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(isAwake ? mood.activeScale : 1)
        .animation(.easeInOut(duration: mood.duration).repeatForever(autoreverses: true), value: isAwake)
        .onAppear { isAwake = true }
    }
}

private struct PixelPetSprite {
    let x: Int
    let y: Int
    let color: Color

    static func sprite(for kind: PixelPetKind, tint: Color) -> [PixelPetSprite] {
        switch kind {
        case .sprout:
            return body(
                fill: Color(red: 0.40, green: 0.78, blue: 0.42),
                shade: Color(red: 0.22, green: 0.50, blue: 0.28),
                accent: Color(red: 0.88, green: 0.96, blue: 0.48),
                extras: [
                    (7, 1, Color(red: 0.20, green: 0.62, blue: 0.32)), (8, 1, Color(red: 0.20, green: 0.62, blue: 0.32)),
                    (6, 2, Color(red: 0.30, green: 0.76, blue: 0.38)), (7, 2, Color(red: 0.30, green: 0.76, blue: 0.38)),
                    (8, 2, Color(red: 0.20, green: 0.62, blue: 0.32)), (9, 2, Color(red: 0.20, green: 0.62, blue: 0.32))
                ]
            )
        case .ember:
            return body(
                fill: Color(red: 0.96, green: 0.42, blue: 0.24),
                shade: Color(red: 0.62, green: 0.18, blue: 0.16),
                accent: Color(red: 1.00, green: 0.82, blue: 0.32),
                extras: [
                    (5, 4, Color(red: 0.98, green: 0.58, blue: 0.22)), (10, 4, Color(red: 0.98, green: 0.58, blue: 0.22)),
                    (6, 3, Color(red: 0.96, green: 0.42, blue: 0.24)), (9, 3, Color(red: 0.96, green: 0.42, blue: 0.24)),
                    (7, 1, Color(red: 1.00, green: 0.72, blue: 0.20)), (8, 2, Color(red: 0.96, green: 0.32, blue: 0.20))
                ]
            )
        case .drop:
            return body(
                fill: Color(red: 0.28, green: 0.66, blue: 0.96),
                shade: Color(red: 0.12, green: 0.35, blue: 0.72),
                accent: Color(red: 0.78, green: 0.94, blue: 1.00),
                extras: [
                    (7, 2, Color(red: 0.40, green: 0.76, blue: 1.00)), (8, 2, Color(red: 0.40, green: 0.76, blue: 1.00)),
                    (6, 3, Color(red: 0.28, green: 0.66, blue: 0.96)), (9, 3, Color(red: 0.28, green: 0.66, blue: 0.96))
                ]
            )
        case .spark:
            return body(
                fill: Color(red: 0.98, green: 0.78, blue: 0.22),
                shade: Color(red: 0.78, green: 0.44, blue: 0.12),
                accent: Color(red: 1.00, green: 0.96, blue: 0.58),
                extras: [
                    (4, 6, Color(red: 0.32, green: 0.68, blue: 0.42)), (11, 6, Color(red: 0.32, green: 0.68, blue: 0.42)),
                    (7, 1, Color(red: 1.00, green: 0.94, blue: 0.30)), (8, 2, Color(red: 0.98, green: 0.78, blue: 0.22))
                ]
            )
        case .luna:
            return body(
                fill: Color(red: 0.58, green: 0.48, blue: 0.90),
                shade: Color(red: 0.32, green: 0.26, blue: 0.62),
                accent: Color(red: 0.96, green: 0.88, blue: 1.00),
                extras: [
                    (4, 5, Color(red: 0.70, green: 0.62, blue: 0.96)), (11, 5, Color(red: 0.70, green: 0.62, blue: 0.96)),
                    (3, 6, Color(red: 0.58, green: 0.48, blue: 0.90)), (12, 6, Color(red: 0.58, green: 0.48, blue: 0.90)),
                    (8, 2, Color(red: 0.96, green: 0.88, blue: 1.00))
                ]
            )
        case .pippin:
            return body(
                fill: Color(red: 0.62, green: 0.58, blue: 0.52),
                shade: Color(red: 0.36, green: 0.34, blue: 0.32),
                accent: Color(red: 0.78, green: 0.90, blue: 0.60),
                extras: [
                    (5, 3, Color(red: 0.50, green: 0.48, blue: 0.44)), (10, 3, Color(red: 0.50, green: 0.48, blue: 0.44)),
                    (7, 2, Color(red: 0.78, green: 0.90, blue: 0.60)), (8, 2, Color(red: 0.78, green: 0.90, blue: 0.60))
                ]
            )
        }
    }

    private static func body(fill: Color, shade: Color, accent: Color, extras: [(Int, Int, Color)]) -> [PixelPetSprite] {
        var pixels: [PixelPetSprite] = []
        let rows: [(Int, ClosedRange<Int>)] = [
            (4, 6...9), (5, 5...10), (6, 4...11), (7, 4...11),
            (8, 4...11), (9, 5...10), (10, 5...10), (11, 6...9)
        ]

        for (y, range) in rows {
            for x in range {
                let color = (x == range.lowerBound || x == range.upperBound || y == 11) ? shade : fill
                pixels.append(PixelPetSprite(x: x, y: y, color: color))
            }
        }

        pixels += [
            PixelPetSprite(x: 6, y: 7, color: .black),
            PixelPetSprite(x: 9, y: 7, color: .black),
            PixelPetSprite(x: 7, y: 9, color: accent),
            PixelPetSprite(x: 8, y: 9, color: accent),
            PixelPetSprite(x: 6, y: 12, color: shade),
            PixelPetSprite(x: 9, y: 12, color: shade)
        ]

        pixels += extras.map { PixelPetSprite(x: $0.0, y: $0.1, color: $0.2) }
        return pixels
    }
}

private extension PetMood {
    var pixelLift: CGFloat {
        switch self {
        case .idle: 0.25
        case .happy: 0.45
        case .excited: 0.7
        }
    }
}
