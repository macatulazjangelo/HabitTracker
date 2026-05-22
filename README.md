# HabitTracker

HabitTracker is an iOS habit companion app prototype built with SwiftUI and SwiftData. The app is designed around daily habits, journaling, streaks, and collectible pixel-art pets that grow with consistency.

The product direction is a mix of a calm productivity tracker and a cozy companion game. Users create habits, choose a pet for each one, write a short check-in before marking a habit complete, and review progress through streaks, journal entries, and a GitHub-style activity chart.

## Current App Experience

- Create daily habits with a selected pixel-art companion.
- Choose whether the pet represents a single habit or a main shared companion.
- Complete a habit only after writing a journal check-in about what was actually done.
- Track streaks, total completions, recent completed days, and pet growth stage.
- Review activity in contribution-style grids with Week, Month, Quarter, and Year ranges.
- Swipe right on a habit row to delete it, with a confirmation alert and smoother removal animation.
- Open a habit detail screen from a custom card with a visible Details cue.
- Configure daily reminders locally through iOS notifications.
- Use the Style Lab to preview an uploaded or captured photo as pixel art or a companion-style image.
- Use custom in-app branding and app icon artwork based on the selected logo direction.

## Technical Notes

The app currently stores data locally using SwiftData.

Core models:

- `Habit`: habit name, reminder settings, selected pet, theme, mode, and completed day history.
- `JournalEntry`: freeform text entries tied to a habit by `habitID`.

Core UI areas:

- `ContentView`: dashboard, today list, habit completion, deletion flow, navigation, and activity overview.
- `AddHabitView`: habit creation, pet selection, theme selection, and pet mode selection.
- `HabitDetailView`: pet status, streak stats, journal entries, activity chart, recent days, and reminders.
- `ActivityGridView`: contribution-style activity heatmap.
- `PetAvatarView` and `PixelPetSpriteView`: animated pixel companions.
- `StyleLabView`: local photo-to-style preview workflow.

Privacy posture:

- Habit data and journal entries are local-first.
- Photo styling is currently local preview logic, not a cloud upload flow.
- Camera and photo library permissions are declared for the Style Lab feature.

## What I Think Should Be Implemented Next

1. Add edit habit support.

   Users can create and delete habits, but they should also be able to rename a habit, change its pet, change theme, and adjust reminder behavior after creation.

2. Improve the pet progression system.

   The current growth stages are based on streak count. The next step should add visible unlocks: accessories, background objects, pet moods, and simple evolution states tied to milestones.

3. Build a farm or habitat screen.

   This is the natural retention layer. Completed habits should earn small resources that let users decorate a shared space for their pets.

4. Add missed-day recovery rules.

   Duolingo-style retention usually needs streak freezes, grace periods, and gentle re-entry states. This should be designed carefully so the app motivates users without punishing them too much.

5. Add onboarding.

   First launch should explain the loop: choose a habit, pick a companion, check in daily, watch it grow.

6. Add data export and backup.

   Since journal entries may become personally meaningful, users should eventually be able to export or back up their data safely.

## What Can Be Better

- The activity chart needs month labels and richer accessibility descriptions.
- The Style Lab is currently a local visual preview; a production-quality version would need a stronger image pipeline and clearer saved-output behavior.
- The pet art system is code-generated pixel art. It works well for prototyping, but production pets should likely use a consistent asset pipeline with designed sprite sheets.
- Reminder scheduling should support per-habit enabled/disabled state and better notification management.
- The journal experience should eventually support browsing all entries, search, filters, and weekly reflection summaries.
- Data deletion is local and immediate after confirmation; a future version could support undo.
- The app should add UI tests for the core create, complete, journal, delete, and navigation flows.

## Security And Safety Considerations

- Keep the first test version local-only until the data model and privacy behavior are stable.
- Do not sync journal content to any backend without explicit user consent and encryption planning.
- If AI image generation or cloud image processing is added later, show clear consent language before uploading photos.
- If user accounts are introduced, use Sign in with Apple and avoid storing sensitive user profile data unless required.
- Add a clear data deletion and export path before any public release.

## Development Status

This is an active prototype. The current priority should be validating the daily loop on a real iPhone: create a habit, complete it with a journal note, see the pet state update, review activity, and return the next day.

