//
//  ActivityGridView.swift
//  HabitTracker
//
//  Created by Codex on 5/22/26.
//

import SwiftUI

enum ActivityRange: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    case quarter = "Quarter"
    case year = "Year"

    var id: String { rawValue }

    var weeks: Int {
        switch self {
        case .week:
            1
        case .month:
            5
        case .quarter:
            13
        case .year:
            53
        }
    }
}

struct ActivityGridView: View {
    let dateCounts: [Date: Int]
    let tint: Color
    var range: ActivityRange = .quarter

    private let calendar = Calendar.current
    private let spacing: CGFloat = 4

    private var startDate: Date {
        let today = Date.now.startOfDayLocal
        let weekdayOffset = calendar.component(.weekday, from: today) - 1
        let endOfWeek = calendar.date(byAdding: .day, value: 6 - weekdayOffset, to: today) ?? today
        let firstDay = calendar.date(byAdding: .day, value: -(range.weeks * 7 - 1), to: endOfWeek) ?? today
        return firstDay.startOfDayLocal
    }

    private var days: [Date] {
        (0..<(range.weeks * 7)).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: startDate)?.startOfDayLocal
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { proxy in
                if range == .year {
                    ScrollView(.horizontal, showsIndicators: false) {
                        grid(cellSize: 11)
                            .frame(width: CGFloat(range.weeks) * 11 + CGFloat(range.weeks - 1) * spacing, alignment: .leading)
                    }
                } else {
                    let cellSize = cellSize(for: proxy.size.width)
                    grid(cellSize: cellSize)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(height: 7 * 22 + 6 * spacing)

            HStack(spacing: 5) {
                Text("Less")
                ForEach(0..<5, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(sampleColor(for: level))
                        .frame(width: 13, height: 13)
                }
                Text("More")
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)
        }
    }

    private func grid(cellSize: CGFloat) -> some View {
        let rows = Array(repeating: GridItem(.fixed(cellSize), spacing: spacing), count: 7)

        return LazyHGrid(rows: rows, spacing: spacing) {
            ForEach(days, id: \.self) { date in
                RoundedRectangle(cornerRadius: min(3, cellSize / 4), style: .continuous)
                    .fill(color(for: date))
                    .frame(width: cellSize, height: cellSize)
                    .accessibilityLabel(accessibilityText(for: date))
            }
        }
    }

    private func cellSize(for width: CGFloat) -> CGFloat {
        guard range.weeks > 1 else { return 13 }
        let available = width - CGFloat(range.weeks - 1) * spacing
        return max(9, min(22, floor(available / CGFloat(range.weeks))))
    }

    private func color(for date: Date) -> Color {
        sampleColor(for: min(dateCounts[date, default: 0], 4))
    }

    private func sampleColor(for level: Int) -> Color {
        switch level {
        case 0:
            Color(.tertiarySystemFill)
        case 1:
            tint.opacity(0.28)
        case 2:
            tint.opacity(0.46)
        case 3:
            tint.opacity(0.68)
        default:
            tint
        }
    }

    private func accessibilityText(for date: Date) -> String {
        let count = dateCounts[date, default: 0]
        let dateText = date.formatted(date: .abbreviated, time: .omitted)
        return count == 0 ? "No completions on \(dateText)" : "\(count) completions on \(dateText)"
    }
}
