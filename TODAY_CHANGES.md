# HabitTracker Changes - 2026-05-22

## Summary

Today the app moved from a checklist-style habit tracker toward a retention-focused habit companion system. The core direction is now: users complete real habits, write a short journal note, and see that effort become visible through a growing companion, garden progress, rewards, and actionable insights.

## Changes Made

### Habit Editing

- Added edit habit support.
- Users can update habit name, companion, companion mode, theme, reminder time, duration, overdue window, and keystone status.
- Editing preserves existing streaks, journal history, and completion data.

### Premium Today Experience

- Reworked the main app into native tabs: Today, Habits, Insights, and Garden.
- Made Today the primary planning screen instead of a simple list.
- Added a large daily hero with progress, companion state, activity grid, level, coins, and next unlock.
- Added a "Next tiny win" card so the user immediately knows what to do next.
- Grouped habits into Morning, Afternoon, Evening, and Flexible Today sections.
- Added status labels for upcoming, active, done, skipped, and deferred habits.

### Healthy Habit Recovery

- Added "Defer" and "Skip gently" actions.
- Added skipped-day tracking and deferred habit timing.
- Added recovery copy that avoids shame and encourages restarting.
- Updated notification copy to be gentler and less streak-pressure based.

### Journal-Required Completion

- Habit completion still requires a written journal note.
- Completion now saves both the habit check-in and a journal entry.
- The completion flow now feeds the companion reward system.

### Growth Companion System

- Added a local-first `Companion` model.
- Added companion level, XP, total XP, coins, mood, growth stage, equipped cosmetics, and equipped room items.
- Added a `RewardEvent` model for recent growth history.
- Added a `GrowthCompanionService` for reward calculation, level progression, comeback rewards, and mood behavior.
- Added reward rules based on habit duration:
  - Easy: 10 XP / 2 coins
  - Medium: 20 XP / 4 coins
  - Hard: 35 XP / 7 coins
- Added streak bonus XP without punishing missed days.
- Added comeback bonus XP after 2+ inactive days with prior habit history.
- Added level curve: `80 + (level - 1) * 35`.

### Rewards And Inventory

- Added starter unlocks from Level 2 through Level 10.
- Added a 7-day streak badge.
- Added inventory UI in the Garden tab.
- Users can equip unlocked cosmetics and room/garden items.
- Locked items explain exactly how to unlock them.
- Rewards are cosmetic only and do not block habit tracking.

### Garden And Companion Detail

- Upgraded the Garden tab into a companion detail area.
- Shows the companion visual, mood, level, XP progress, coins, next unlock, inventory, equipped items, and recent reward events.
- Kept the existing per-habit pet tiles so each habit still has personality.
- Kept Style Lab accessible from Garden for custom photo-to-style experiments.

### Insights

- Added actionable insight cards instead of raw analytics only.
- Insights include:
  - Best next action
  - Strongest habit
  - Overload warning
  - Journal signal
- Added calendar-style activity visualization with range controls.

### Accessibility And Native Feel

- Continued using SwiftUI-native navigation, tabs, sheets, buttons, and SF Symbols.
- Added larger tap targets for key habit actions.
- Added Reduce Motion-aware reward animation behavior.
- Added explicit labels and status text so habit state is not color-only.

### Tests

- Added unit tests for:
  - Medium habit reward calculation
  - Companion level-up curve
  - Level unlock behavior
  - Comeback bonus behavior
- Existing streak tests remain in place.

## Verification

- Generic iOS build succeeded.
- Unit tests succeeded for habit stats and reward logic.
- The app installed and launched successfully in the iOS Simulator.
- The full UI test scheme hit a CoreSimulator invalid device state during one run, after several UI launch tests had passed. This appeared to be simulator instability rather than a code assertion failure.

## Recommended Next Improvements

### 1. Add Proper SwiftData Migration

The app now has new SwiftData models and fields. Before wider testing or TestFlight, add an explicit migration plan so existing local data remains safe across schema changes.

### 2. Refactor Large Views

`ContentView.swift` now contains many Today, Garden, Inventory, Insight, and reward UI components. Split these into focused files:

- `TodayView.swift`
- `HabitTimelineView.swift`
- `CompanionCard.swift`
- `GardenView.swift`
- `InventoryView.swift`
- `InsightsView.swift`
- `RewardFeedbackView.swift`

### 3. Add Companion Naming And Onboarding

Let the user name their main companion during first setup. Keep onboarding short: create one habit, pick a companion, name it, then start.

### 4. Add Real Companion Art Assets

Current visuals use the existing pixel pet system and SF Symbols. The next polish step is a cohesive set of custom companion poses, room items, and unlock art.

### 5. Add Focus Timer For Timed Habits

For study, work, workout, or mindfulness habits, add an optional timer. Completing the timer should give a larger reward, while stopping early should simply pause growth.

### 6. Add End-Of-Day Summary

At night, show:

- Habits completed
- Journal notes written
- Energy earned
- Items unlocked
- A gentle prompt for tomorrow

### 7. Add Widgets And App Intents

High-retention next step:

- Next Habit widget
- Today Progress widget
- Companion status widget
- Quick Check-In shortcut

### 8. Add iCloud Sync And Export

Before this becomes a long-term personal habit system, add iCloud sync and a simple export option for journals and habit history.

### 9. Improve Insights With Real Recommendations

The current insights are useful but basic. Next version should detect:

- Best completion time
- Habits that are too large
- Habits frequently skipped
- Best weekday
- Suggested schedule changes

### 10. Add Settings For Notification Intensity

Add notification modes:

- Off
- Gentle
- Standard
- Persistent

Keep the default gentle.
