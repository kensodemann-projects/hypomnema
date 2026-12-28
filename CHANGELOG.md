# Changelog

## [0.3.1] - 2026-12-28

### Fixed
- Stretch the phone Mood summary cards to one shared height and center each card's content, so Avg mood, Entries, and Days or Weeks line up.
- Stretch the desktop Journal tab bar across the content area, with Entries, Mood Trend, and Journaling Goal left-justified.

## [0.3.0] - 2026-12-27

### Added
- Create a once-per-day journaling goal on first sign-in. Show its progress on the Dashboard, as a pill in the journal, and on the Journaling Goal page, including streaks and period history. Change the count and period, and keep earlier periods under the setting that judged them.
- Show a mood trend in the journal for the last 30 days, 90 days, or year. Daily or weekly average moods are plotted in their colors on a calendar-time axis, with gaps and a line break after 7 or more empty days. Tap a point to browse that period's entries.

### Changed
- Use the available desktop width on Journal Detail and Journaling Goal so those panes fill as the window grows.

### Fixed
- Keep Cancel and Save visible in the desktop journal editor when the window is short, by scrolling only the form body.

## [0.2.1] - 2026-12-06

### Fixed
- Respect the system safe area on all platforms so content is not drawn under status bars, notches, or display cutouts.
- Stop the journal entry text field from growing without bound while editing.
- Replace default Flutter launcher icons with the sign-in logo on web, Android, iOS, macOS, Windows, and Linux, including adaptive Android icons and Safari Add to Home Screen artwork.

## [0.2.0] - 2026-12-05

### Added
- Sign in with email and password, request a password reset email, and keep the app behind that sign-in. Journal entries are stored for the signed-in user.
- Move between Dashboard, Journal, and Archive from a phone bottom bar or a desktop rail, and confirm before signing out.
- Write a journal entry with a subject, a mood from 1 to 5, and text. Entries are listed by week, can be edited for 24 hours after they are created, and can be marked private so the subject and text stay hidden.
- Suggest a writing prompt with I'm stuck.
- Follow the system light and dark setting with an indigo theme, and show the app version on the sign-in screen.

