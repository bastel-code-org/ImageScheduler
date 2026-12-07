# ImageScheduler
[![Version](https://img(PUNKT)shields(PUNKT)io/github/v/tag/bastel-code-org/ImageScheduler(PUNKT)svg?style=flat-square)](https://github(PUNKT)com/bastel-code-org/ImageScheduler/tags)
[![Stars](https://img(PUNKT)shields(PUNKT)io/github/stars/bastel-code-org/ImageScheduler(PUNKT)svg?style=flat-square)](https://github(PUNKT)com/bastel-code-org/ImageScheduler/stargazers)
[![License](https://img(PUNKT)shields(PUNKT)io/github/license/bastel-code-org/ImageScheduler(PUNKT)svg?style=flat-square)](https://github(PUNKT)com/bastel-code-org/ImageScheduler/blob/main/LICENSE)


Show the right image at the right time – one-time windows, daily, weekly, monthly or yearly
repetition, priorities and a fallback. Switches exactly at the boundary (no polling) and comes
with SwiftUI, AppKit and UIKit views.

- macOS 11+ / iOS 14+ (SwiftUI views: macOS 12+ / iOS 15+)
- No dependencies, MIT License
- Source compatible with 1.0

## Installation

Swift Package Manager:

```swift
.package(url: "https://github.com/bastel-code-org//ImageScheduler.git", from: "1.1.0")
```

## Defining a schedule

```swift
import ImageScheduler

let scheduler = ImageScheduler(items: [
    .daily(from: 6, to: 20, name: "sun"),                  // every day 06:00–20:00
    .daily(from: 20, to: 6, name: "moon"),                 // across midnight
    .yearly(from: .init(12, 1), to: .init(12, 26),         // every year, days inclusive
            name: "christmas", priority: 1),               // wins over sun/moon
    ImageSchedulerItem(start: launchDate, end: launchEnd,  // one-time window (as in 1.0)
                       name: "launch", priority: 2),
    .starting(someDate, name: "unlocked")                  // from a date on, forever
], fallbackName: "default")
```

| Item | Meaning |
|---|---|
| `ImageSchedulerItem(start:end:name:)` | one-time window, both ends inclusive |
| `recurrence:` `.daily` `.weekly` `.monthly` `.yearly` | repeats the window from its first occurrence |
| `priority:` | higher wins; equal priority → first in the list |
| `.daily(from:to:name:)` | time of day; `6` or `.init(6, 30)` |
| `.yearly(from:to:name:)` | `MonthDay(month, day)`, may cross New Year |
| `.starting(_:name:)` | active from a date on |

## Querying

```swift
scheduler.imageName()                 // name of the winning item or fallbackName
scheduler.activeItem(at: date)        // winning item
scheduler.activeItems(at: date)       // all active items, highest priority first
scheduler.nextChange()                // exact instant of the next switch
scheduler.changes(from: a, to: b)     // all switches in a range
scheduler.invalidItems                // items with end < start
item.isActive(at: date)
item.occurrence(containing: date)     // concrete DateInterval of a repeating item
```

All functions take an optional `calendar` (defaults to `.current`), so time zones and
daylight saving time are handled the way the user sees them.

## SwiftUI

```swift
ScheduledImage(scheduler)                       // image from the asset catalog, cross-fades
    .frame(width: 300, height: 300)

ScheduledView(scheduler) { item in              // anything you like
    Text(item?.name ?? "–")
}

ScheduledImage(scheduler, date: testDate)       // fixed date for previews / tests

TimelineView(ImageSchedulerTimelineSchedule(scheduler: scheduler)) { context in
    // your own view, updated exactly at each change
}
```

## Observable clock

`ImageSchedulerClock` is an `ObservableObject` that keeps `currentItem` / `currentName` up to date.
It fires one timer at the next change and also refreshes on clock, time-zone and day changes and
when the Mac wakes up (or the iOS app returns to the foreground).

```swift
@StateObject private var clock = ImageSchedulerClock(scheduler: scheduler)

Image(clock.currentName ?? "default")
clock.simulatedDate = someDate     // "simulate date" for testing; nil = real time
```

## AppKit / UIKit

```swift
// macOS – the 1.0 initializer still works
let view = ImageSchedulerView(frame: rect, items: items)

// new
let view = ImageSchedulerView(frame: rect, scheduler: scheduler)
view.imageScaling = .scaleProportionallyUpOrDown
view.crossfadeDuration = 0.5
view.imageProvider = { name in NSImage(contentsOf: folder.appendingPathComponent("\(name).png")) }
view.simulatedDate = testDate

// iOS
let view = ImageSchedulerUIView(frame: rect, scheduler: scheduler)
view.imageContentMode = .scaleAspectFill
```

## Example

`ExampleApp/` contains an AppKit example (`AppDelegate.swift`, `ViewController.swift`) and a
SwiftUI view (`SwiftUIExample.swift`) using the `sun`, `moon` and `cloud` images from
`Assets.xcassets`.

## License

MIT – see [LICENSE](LICENSE). © Bastel & Code
