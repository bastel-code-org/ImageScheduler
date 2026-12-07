//
//  ScheduledViews.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

#if canImport(SwiftUI)
import SwiftUI

/// A `TimelineSchedule` that updates exactly at the scheduler's change instants.
///
/// ```swift
/// TimelineView(ImageSchedulerTimelineSchedule(scheduler: scheduler)) { context in
///     Text(scheduler.imageName(at: context.date) ?? "–")
/// }
/// ```
@available(macOS 12.0, iOS 15.0, *)
public struct ImageSchedulerTimelineSchedule: TimelineSchedule {
    public let scheduler: ImageScheduler

    public init(scheduler: ImageScheduler) {
        self.scheduler = scheduler
    }

    public func entries(from startDate: Date, mode: TimelineScheduleMode) -> Entries {
        Entries(scheduler: scheduler, upcoming: startDate)
    }

    public struct Entries: Sequence, IteratorProtocol {
        let scheduler: ImageScheduler
        var upcoming: Date?

        public mutating func next() -> Date? {
            guard let current = upcoming else { return nil }
            upcoming = scheduler.nextChange(after: current)
            return current
        }
    }
}

/// Shows whatever you like for the currently active item; updates by itself.
///
/// ```swift
/// ScheduledView(scheduler) { item in
///     Text(item?.name ?? "nothing scheduled")
/// }
/// ```
@available(macOS 12.0, iOS 15.0, *)
public struct ScheduledView<Content: View>: View {
    private let scheduler: ImageScheduler
    private let date: Date?
    private let content: (ImageSchedulerItem?) -> Content

    /// - Parameter date: optional fixed date (previews, tests, "simulate date").
    public init(_ scheduler: ImageScheduler, date: Date? = nil,
                @ViewBuilder content: @escaping (ImageSchedulerItem?) -> Content) {
        self.scheduler = scheduler
        self.date = date
        self.content = content
    }

    public var body: some View {
        if let date {
            content(scheduler.activeItem(at: date))
        } else {
            TimelineView(ImageSchedulerTimelineSchedule(scheduler: scheduler)) { context in
                content(scheduler.activeItem(at: context.date))
            }
        }
    }
}

/// Shows the image of the active item (or `fallbackName`) from an asset catalog,
/// with a cross-fade when it changes.
///
/// ```swift
/// ScheduledImage(scheduler)
///     .frame(width: 300, height: 300)
/// ```
@available(macOS 12.0, iOS 15.0, *)
public struct ScheduledImage: View {
    private let scheduler: ImageScheduler
    private let bundle: Bundle?
    private let contentMode: ContentMode
    private let date: Date?
    private let animation: Animation?

    public init(_ scheduler: ImageScheduler,
                bundle: Bundle? = nil,
                contentMode: ContentMode = .fit,
                date: Date? = nil,
                animation: Animation? = .easeInOut(duration: 0.4)) {
        self.scheduler = scheduler
        self.bundle = bundle
        self.contentMode = contentMode
        self.date = date
        self.animation = animation
    }

    public var body: some View {
        if let date {
            imageView(for: scheduler.imageName(at: date))
        } else {
            TimelineView(ImageSchedulerTimelineSchedule(scheduler: scheduler)) { context in
                imageView(for: scheduler.imageName(at: context.date))
            }
        }
    }

    private func imageView(for name: String?) -> some View {
        ZStack {
            if let name {
                Image(name, bundle: bundle)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
                    .id(name)
                    .transition(.opacity)
            }
        }
        .animation(animation, value: name)
    }
}
#endif
