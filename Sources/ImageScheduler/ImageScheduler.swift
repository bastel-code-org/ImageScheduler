//
//  ImageScheduler.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

import Foundation

/// Platform-independent schedule: which item is active when, and when the next change happens.
///
/// ```swift
/// let scheduler = ImageScheduler(items: [
///     .daily(from: 6, to: 20, name: "sun"),
///     .daily(from: 20, to: 6, name: "moon"),
///     .yearly(from: .init(12, 1), to: .init(12, 26), name: "christmas", priority: 1)
/// ], fallbackName: "cloud")
///
/// scheduler.imageName()          // "christmas" in December, otherwise "sun" or "moon"
/// scheduler.nextChange()         // exact date of the next switch
/// ```
public struct ImageScheduler: Hashable, Sendable {
    public var items: [ImageSchedulerItem]
    /// Used when no item is active.
    public var fallbackName: String?
    public var calendar: Calendar

    public init(items: [ImageSchedulerItem], fallbackName: String? = nil, calendar: Calendar = .current) {
        self.items = items
        self.fallbackName = fallbackName
        self.calendar = calendar
    }

    /// All items active at `date`, highest priority first (ties keep list order).
    public func activeItems(at date: Date = Date()) -> [ImageSchedulerItem] {
        items.enumerated()
            .filter { $0.element.isActive(at: date, calendar: calendar) }
            .sorted { lhs, rhs in
                lhs.element.priority != rhs.element.priority
                    ? lhs.element.priority > rhs.element.priority
                    : lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    /// The item that wins at `date`.
    public func activeItem(at date: Date = Date()) -> ImageSchedulerItem? {
        activeItems(at: date).first
    }

    /// Name of the winning item, or `fallbackName`.
    public func imageName(at date: Date = Date()) -> String? {
        activeItem(at: date)?.name ?? fallbackName
    }

    /// The next instant after `date` at which the result of `activeItem(at:)` may change.
    /// `nil` when nothing will ever change again.
    public func nextChange(after date: Date = Date()) -> Date? {
        items.compactMap { $0.nextTransition(after: date, calendar: calendar) }.min()
    }

    /// All change instants in `from...to` (at most `limit`), e.g. for building a timeline.
    public func changes(from start: Date, to end: Date, limit: Int = 1_000) -> [Date] {
        var result: [Date] = []
        var cursor = start
        while result.count < limit, let next = nextChange(after: cursor), next <= end {
            result.append(next)
            cursor = next
        }
        return result
    }

    /// The first item with the given name.
    public func item(named name: String) -> ImageSchedulerItem? {
        items.first { $0.name == name }
    }

    /// Items whose `end` lies before `start` (never active – probably a typo).
    public var invalidItems: [ImageSchedulerItem] {
        items.filter { !$0.isValid }
    }
}
