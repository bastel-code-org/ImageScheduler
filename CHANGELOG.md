# Changelog

## 1.1.4

### Fixed
- Yearly windows ending on February 28 (e.g. `.yearly(from: .init(2, 1), to: .init(2, 28), name:)`) were
  not active on February 28 in non-leap years.
- Installation URL in the README.

## 1.1.3
- Repository moved to [bastel-code-org](https://github.com/bastel-code-org/ImageScheduler).

## 1.1.0

### New
- iOS 14+ support (in addition to macOS 11+).
- `ImageScheduler`: priorities, fallback name, `activeItems(at:)`, `nextChange(after:)`,
  `changes(from:to:)`, `item(named:)`, `invalidItems`.
- Repeating windows: `recurrence` `.daily`, `.weekly`, `.monthly`, `.yearly`.
- Convenience items: `.daily(from:to:name:)`, `.yearly(from:to:name:)`, `.starting(_:name:)`.
- `ImageSchedulerItem.isActive(at:)`, `occurrence(containing:)`, `nextTransition(after:)`, `isValid`.
- `ImageSchedulerItem` is `Codable`, `Hashable` and `Sendable` (decodes 1.0 data without the new fields).
- `ImageSchedulerClock` (ObservableObject): exact timer at the next change, refresh on clock/time zone/day
  change and wake, `simulatedDate` for testing.
- SwiftUI: `ScheduledImage`, `ScheduledView`, `ImageSchedulerTimelineSchedule` (macOS 12+ / iOS 15+).
- UIKit: `ImageSchedulerUIView`.
- `ImageSchedulerView` (AppKit): cross-fade, `imageScaling`, `imageProvider`, `bundle`, `simulatedDate`,
  `reloadImage()`, `init(frame:scheduler:bundle:)`.
- Unit tests.

### Changed
- `ImageSchedulerView` switches exactly at the boundary instead of checking once a minute,
  and its timer no longer outlives the view.
- Removed the redundant `DEBUG`/`RELEASE` defines from `Package.swift` (SwiftPM sets `DEBUG` itself).
- Example app updated to the current API (it still used the old `ImageScheduleItem` name).

### Compatibility
- `ImageSchedulerItem(start:end:name:)` and `ImageSchedulerView(frame:items:)` work unchanged.
- `ImageScheduleItem` is available as a deprecated alias.

## 1.0.1
- Swift settings in `Package.swift`.

## 1.0.0
- First release: `ImageSchedulerItem` and `ImageSchedulerView` (AppKit).
