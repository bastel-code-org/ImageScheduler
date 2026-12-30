//
//  ImageSchedulerItem.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

import Foundation

/// A time window in which an image (identified by `name`) is active.
///
/// The window is inclusive on both ends: the item is active when
/// `start <= date && date <= end`. With a `recurrence`, the window repeats
/// (every day, week, month or year), starting at the first occurrence.
public struct ImageSchedulerItem: Hashable, Sendable {

    /// How a time window repeats.
    public enum Recurrence: String, Hashable, Codable, Sendable, CaseIterable {
        case never, daily, weekly, monthly, yearly

        var step: (component: Calendar.Component, value: Int)? {
            switch self {
            case .never:   return nil
            case .daily:   return (.day, 1)
            case .weekly:  return (.day, 7)
            case .monthly: return (.month, 1)
            case .yearly:  return (.year, 1)
            }
        }
    }

    public let start: Date
    public let end: Date
    public let name: String
    /// Repetition of the window. Default: `.never` (one-time window).
    public var recurrence: Recurrence
    /// Higher priority wins when several items are active at the same time.
    /// With equal priority, the item listed first wins (same as in 1.0).
    public var priority: Int

    public init(start: Date, end: Date, name: String, recurrence: Recurrence = .never, priority: Int = 0) {
        self.start = start
        self.end = end
        self.name = name
        self.recurrence = recurrence
        self.priority = priority
    }

    /// `false` if `end` lies before `start` – such an item is never active.
    public var isValid: Bool { end >= start }

    // MARK: - Queries

    /// Whether the item is active at `date`.
    public func isActive(at date: Date = Date(), calendar: Calendar = .current) -> Bool {
        occurrence(containing: date, calendar: calendar) != nil
    }

    /// The concrete occurrence (start…end) that contains `date`, if any.
    public func occurrence(containing date: Date, calendar: Calendar = .current) -> DateInterval? {
        guard isValid else { return nil }
        guard let step = recurrence.step else {
            return (date >= start && date <= end) ? DateInterval(start: start, end: end) : nil
        }
        guard date >= start else { return nil }
        let n = elapsedSteps(until: date, step: step, calendar: calendar)
        for index in [n, n - 1] where index >= 0 {
            if let interval = occurrence(index: index, step: step, calendar: calendar),
               date >= interval.start, date <= interval.end {
                return interval
            }
        }
        return nil
    }

    /// The next instant after `date` at which this item becomes active or inactive.
    /// For an end, that is the first representable instant after `end`.
    public func nextTransition(after date: Date, calendar: Calendar = .current) -> Date? {
        guard isValid else { return nil }
        guard let step = recurrence.step else {
            return [start, Self.instant(after: end)].filter { $0 > date }.min()
        }
        if date < start { return start }
        let n = elapsedSteps(until: date, step: step, calendar: calendar)
        var candidates: [Date] = []
        for index in (n - 1)...(n + 2) where index >= 0 {
            if let interval = occurrence(index: index, step: step, calendar: calendar) {
                candidates.append(interval.start)
                candidates.append(Self.instant(after: interval.end))
            }
        }
        return candidates.filter { $0 > date }.min()
    }

    // MARK: - Helpers

    private func elapsedSteps(until date: Date, step: (component: Calendar.Component, value: Int),
                              calendar: Calendar) -> Int {
        let units = calendar.dateComponents([step.component], from: start, to: date).value(for: step.component) ?? 0
        return max(0, units / step.value)
    }

    private func occurrence(index: Int, step: (component: Calendar.Component, value: Int),
                            calendar: Calendar) -> DateInterval? {
        guard let s = calendar.date(byAdding: step.component, value: index * step.value, to: start),
              let e = occurrenceEnd(index: index, step: step, calendar: calendar),
              e >= s else { return nil }
        return DateInterval(start: s, end: e)
    }

    private func occurrenceEnd(index: Int, step: (component: Calendar.Component, value: Int),
                               calendar: Calendar) -> Date? {
        // A yearly window ending at midnight ends with the previous day, so that day is what repeats.
        // Repeating midnight itself would turn "end of Feb 28" (= Feb 29, 00:00 in a leap year)
        // into Feb 28, 00:00 in other years and lose the whole last day.
        if recurrence == .yearly, end > start, calendar.startOfDay(for: end) == end {
            return calendar.date(byAdding: .day, value: -1, to: end)
                .flatMap { calendar.date(byAdding: step.component, value: index * step.value, to: $0) }
                .flatMap { calendar.date(byAdding: .day, value: 1, to: $0) }
        }
        return calendar.date(byAdding: step.component, value: index * step.value, to: end)
    }

    static func instant(after date: Date) -> Date {
        Date(timeIntervalSinceReferenceDate: date.timeIntervalSinceReferenceDate.nextUp)
    }
}

// MARK: - Convenience constructors

extension ImageSchedulerItem {

    /// A time of day, e.g. `TimeOfDay(6, 30)` or simply `6` (integer literal = full hour).
    public struct TimeOfDay: Hashable, Sendable, ExpressibleByIntegerLiteral {
        public var hour: Int
        public var minute: Int

        public init(_ hour: Int, _ minute: Int = 0) {
            self.hour = hour
            self.minute = minute
        }

        public init(integerLiteral value: Int) {
            self.init(value)
        }
    }

    /// A day in the year, e.g. `MonthDay(12, 24)`.
    public struct MonthDay: Hashable, Sendable {
        public var month: Int
        public var day: Int

        public init(_ month: Int, _ day: Int) {
            self.month = month
            self.day = day
        }
    }

    /// Repeats every day from `from` until `to`. Windows across midnight are allowed:
    /// `.daily(from: 20, to: 6, name: "moon")`.
    /// `to` touches the next window only at that exact instant, so `.daily(from: 6, to: 20)`
    /// and `.daily(from: 20, to: 6)` hand over seamlessly.
    public static func daily(from: TimeOfDay, to: TimeOfDay, name: String,
                             priority: Int = 0, calendar: Calendar = .current) -> ImageSchedulerItem {
        let start = calendar.date(from: DateComponents(year: 2000, month: 1, day: 1,
                                                       hour: from.hour, minute: from.minute))!
        var end = calendar.date(from: DateComponents(year: 2000, month: 1, day: 1,
                                                     hour: to.hour, minute: to.minute))!
        if end <= start {
            end = calendar.date(byAdding: .day, value: 1, to: end)!
        }
        return ImageSchedulerItem(start: start, end: end, name: name, recurrence: .daily, priority: priority)
    }

    /// Repeats every year from the start of `from` until the end of `to` (both days included).
    /// Ranges across New Year are allowed: `.yearly(from: MonthDay(12, 1), to: MonthDay(1, 6), name: "christmas")`.
    public static func yearly(from: MonthDay, to: MonthDay, name: String,
                              priority: Int = 0, calendar: Calendar = .current) -> ImageSchedulerItem {
        let start = calendar.date(from: DateComponents(year: 2000, month: from.month, day: from.day))!
        var lastDay = calendar.date(from: DateComponents(year: 2000, month: to.month, day: to.day))!
        if lastDay < start {
            lastDay = calendar.date(byAdding: .year, value: 1, to: lastDay)!
        }
        let end = calendar.date(byAdding: .day, value: 1, to: lastDay)!
        return ImageSchedulerItem(start: start, end: end, name: name, recurrence: .yearly, priority: priority)
    }

    /// Active from `date` on, forever (e.g. "unlocked from December 5th").
    public static func starting(_ date: Date, name: String, priority: Int = 0) -> ImageSchedulerItem {
        ImageSchedulerItem(start: date, end: .distantFuture, name: name, priority: priority)
    }
}

// MARK: - Codable (backwards compatible with 1.0 data without recurrence/priority)

extension ImageSchedulerItem: Codable {
    private enum CodingKeys: String, CodingKey {
        case start, end, name, recurrence, priority
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        start = try c.decode(Date.self, forKey: .start)
        end = try c.decode(Date.self, forKey: .end)
        name = try c.decode(String.self, forKey: .name)
        recurrence = try c.decodeIfPresent(Recurrence.self, forKey: .recurrence) ?? .never
        priority = try c.decodeIfPresent(Int.self, forKey: .priority) ?? 0
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(start, forKey: .start)
        try c.encode(end, forKey: .end)
        try c.encode(name, forKey: .name)
        try c.encode(recurrence, forKey: .recurrence)
        try c.encode(priority, forKey: .priority)
    }
}

/// Old name from the very first version.
@available(*, deprecated, renamed: "ImageSchedulerItem")
public typealias ImageScheduleItem = ImageSchedulerItem
