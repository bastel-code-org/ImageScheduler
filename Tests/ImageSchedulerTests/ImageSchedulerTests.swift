//
//  ImageSchedulerTests.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

import XCTest
@testable import ImageScheduler

final class ImageSchedulerTests: XCTestCase {

    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Berlin")!
        return c
    }()

    private func d(_ y: Int, _ m: Int, _ day: Int, _ h: Int = 0, _ min: Int = 0, _ s: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: day, hour: h, minute: min, second: s))!
    }

    // MARK: One-time windows (1.0 behaviour)

    func testOneTimeWindowIsInclusive() {
        let item = ImageSchedulerItem(start: d(2026, 12, 1), end: d(2026, 12, 24, 23, 59, 59), name: "advent")
        XCTAssertFalse(item.isActive(at: d(2026, 11, 30, 23, 59, 59), calendar: cal))
        XCTAssertTrue(item.isActive(at: d(2026, 12, 1), calendar: cal))
        XCTAssertTrue(item.isActive(at: d(2026, 12, 24, 23, 59, 59), calendar: cal))
        XCTAssertFalse(item.isActive(at: d(2026, 12, 25), calendar: cal))
    }

    func testFirstItemWinsWithEqualPriority() {
        let scheduler = ImageScheduler(items: [
            ImageSchedulerItem(start: d(2026, 1, 1), end: d(2026, 12, 31), name: "a"),
            ImageSchedulerItem(start: d(2026, 1, 1), end: d(2026, 12, 31), name: "b")
        ], calendar: cal)
        XCTAssertEqual(scheduler.imageName(at: d(2026, 6, 1)), "a")
    }

    func testHigherPriorityWins() {
        let scheduler = ImageScheduler(items: [
            ImageSchedulerItem(start: d(2026, 1, 1), end: d(2026, 12, 31), name: "year"),
            ImageSchedulerItem(start: d(2026, 12, 1), end: d(2026, 12, 26), name: "christmas", priority: 5)
        ], calendar: cal)
        XCTAssertEqual(scheduler.imageName(at: d(2026, 6, 1)), "year")
        XCTAssertEqual(scheduler.imageName(at: d(2026, 12, 24)), "christmas")
        XCTAssertEqual(scheduler.activeItems(at: d(2026, 12, 24)).map(\.name), ["christmas", "year"])
    }

    func testFallbackName() {
        let scheduler = ImageScheduler(items: [
            ImageSchedulerItem(start: d(2026, 1, 1), end: d(2026, 1, 31), name: "january")
        ], fallbackName: "default", calendar: cal)
        XCTAssertEqual(scheduler.imageName(at: d(2026, 1, 15)), "january")
        XCTAssertEqual(scheduler.imageName(at: d(2026, 3, 1)), "default")
        XCTAssertNil(scheduler.activeItem(at: d(2026, 3, 1)))
    }

    func testInvalidItems() {
        let bad = ImageSchedulerItem(start: d(2026, 2, 1), end: d(2026, 1, 1), name: "bad")
        let scheduler = ImageScheduler(items: [bad], calendar: cal)
        XCTAssertEqual(scheduler.invalidItems, [bad])
        XCTAssertFalse(bad.isActive(at: d(2026, 1, 15), calendar: cal))
        XCTAssertNil(scheduler.nextChange(after: d(2025, 1, 1)))
    }

    // MARK: Recurrence

    func testDailyAcrossMidnight() {
        let moon = ImageSchedulerItem.daily(from: 20, to: 6, name: "moon", calendar: cal)
        XCTAssertTrue(moon.isActive(at: d(2026, 11, 1, 23, 0), calendar: cal))
        XCTAssertTrue(moon.isActive(at: d(2026, 11, 2, 5, 59, 59), calendar: cal))
        XCTAssertFalse(moon.isActive(at: d(2026, 11, 2, 6, 0, 1), calendar: cal))
        XCTAssertFalse(moon.isActive(at: d(2026, 11, 2, 12, 0), calendar: cal))
    }

    func testDailyHandOverIsSeamless() {
        let scheduler = ImageScheduler(items: [
            .daily(from: 6, to: 20, name: "sun", calendar: cal),
            .daily(from: 20, to: 6, name: "moon", calendar: cal)
        ], calendar: cal)
        XCTAssertEqual(scheduler.imageName(at: d(2026, 11, 1, 12, 0)), "sun")
        XCTAssertEqual(scheduler.imageName(at: d(2026, 11, 1, 20, 0, 1)), "moon")
        XCTAssertEqual(scheduler.imageName(at: d(2026, 11, 2, 6, 0, 1)), "sun")
        // no gap: at every second of a day something is active
        var t = d(2026, 11, 1)
        while t < d(2026, 11, 2) {
            XCTAssertNotNil(scheduler.activeItem(at: t), "gap at \(t)")
            t = t.addingTimeInterval(97)
        }
    }

    func testDailySurvivesDaylightSavingSwitch() {
        // 2026-10-25: clocks go back one hour in Berlin
        let sun = ImageSchedulerItem.daily(from: TimeOfDayHelper.at(6, 30), to: 20, name: "sun", calendar: cal)
        XCTAssertTrue(sun.isActive(at: d(2026, 10, 25, 6, 30), calendar: cal))
        XCTAssertFalse(sun.isActive(at: d(2026, 10, 25, 6, 29), calendar: cal))
    }

    func testWeekly() {
        // Monday, 2 Nov 2026, 08:00–10:00
        let item = ImageSchedulerItem(start: d(2026, 11, 2, 8), end: d(2026, 11, 2, 10), name: "meeting", recurrence: .weekly)
        XCTAssertTrue(item.isActive(at: d(2026, 11, 16, 9), calendar: cal))
        XCTAssertFalse(item.isActive(at: d(2026, 11, 17, 9), calendar: cal))
        XCTAssertFalse(item.isActive(at: d(2026, 10, 26, 9), calendar: cal)) // before first occurrence
    }

    func testYearlyAcrossNewYear() {
        let item = ImageSchedulerItem.yearly(from: .init(12, 1), to: .init(1, 6), name: "christmas", calendar: cal)
        XCTAssertFalse(item.isActive(at: d(2026, 11, 30, 23, 59), calendar: cal))
        XCTAssertTrue(item.isActive(at: d(2026, 12, 1), calendar: cal))
        XCTAssertTrue(item.isActive(at: d(2026, 12, 24, 18), calendar: cal))
        XCTAssertTrue(item.isActive(at: d(2027, 1, 6, 23, 59), calendar: cal))
        XCTAssertFalse(item.isActive(at: d(2027, 1, 7, 0, 0, 1), calendar: cal))
    }

    func testYearlyEndingOnLastDayOfFebruary() {
        let february = ImageSchedulerItem.yearly(from: .init(2, 1), to: .init(2, 28), name: "february", calendar: cal)
        XCTAssertTrue(february.isActive(at: d(2026, 2, 28, 12), calendar: cal))
        XCTAssertFalse(february.isActive(at: d(2026, 3, 1, 0, 0, 1), calendar: cal))
        XCTAssertTrue(february.isActive(at: d(2028, 2, 28, 12), calendar: cal))
        XCTAssertFalse(february.isActive(at: d(2028, 2, 29, 12), calendar: cal))

        let leap = ImageSchedulerItem.yearly(from: .init(2, 1), to: .init(2, 29), name: "leap", calendar: cal)
        XCTAssertTrue(leap.isActive(at: d(2026, 2, 28, 12), calendar: cal))
        XCTAssertFalse(leap.isActive(at: d(2026, 3, 1, 0, 0, 1), calendar: cal))
        XCTAssertTrue(leap.isActive(at: d(2028, 2, 29, 12), calendar: cal))
        XCTAssertFalse(leap.isActive(at: d(2028, 3, 1, 0, 0, 1), calendar: cal))
    }

    func testStarting() {
        let door = ImageSchedulerItem.starting(d(2026, 12, 5), name: "door-5")
        XCTAssertFalse(door.isActive(at: d(2026, 12, 4, 23, 59, 59), calendar: cal))
        XCTAssertTrue(door.isActive(at: d(2026, 12, 5), calendar: cal))
        XCTAssertTrue(door.isActive(at: d(2030, 1, 1), calendar: cal))
    }

    // MARK: Changes

    func testNextChangeOneTime() {
        let scheduler = ImageScheduler(items: [
            ImageSchedulerItem(start: d(2026, 12, 1), end: d(2026, 12, 24), name: "advent")
        ], calendar: cal)
        XCTAssertEqual(scheduler.nextChange(after: d(2026, 11, 1)), d(2026, 12, 1))
        let afterEnd = scheduler.nextChange(after: d(2026, 12, 10))!
        XCTAssertGreaterThan(afterEnd, d(2026, 12, 24))
        XCTAssertLessThan(afterEnd, d(2026, 12, 24, 0, 0, 1))
        XCTAssertNil(scheduler.nextChange(after: d(2026, 12, 25)))
    }

    func testNextChangeDaily() {
        let scheduler = ImageScheduler(items: [
            .daily(from: 6, to: 20, name: "sun", calendar: cal),
            .daily(from: 20, to: 6, name: "moon", calendar: cal)
        ], calendar: cal)
        XCTAssertEqual(scheduler.nextChange(after: d(2026, 11, 1, 12)), d(2026, 11, 1, 20))
        let changes = scheduler.changes(from: d(2026, 11, 1, 12), to: d(2026, 11, 3, 12))
        XCTAssertEqual(changes.count, 8) // per switch: start of one + end of the other
        XCTAssertEqual(changes, changes.sorted())
    }

    // MARK: Codable

    func testDecodesVersion1Data() throws {
        let json = #"{"start": 0, "end": 3600, "name": "sun"}"#.data(using: .utf8)!
        let item = try JSONDecoder().decode(ImageSchedulerItem.self, from: json)
        XCTAssertEqual(item.name, "sun")
        XCTAssertEqual(item.recurrence, .never)
        XCTAssertEqual(item.priority, 0)
    }

    func testCodableRoundTrip() throws {
        let item = ImageSchedulerItem.daily(from: 20, to: 6, name: "moon", priority: 2, calendar: cal)
        let data = try JSONEncoder().encode(item)
        XCTAssertEqual(try JSONDecoder().decode(ImageSchedulerItem.self, from: data), item)
    }

    // MARK: Clock

    @MainActor
    func testClockUsesSimulatedDate() {
        let clock = ImageSchedulerClock(scheduler: ImageScheduler(items: [
            .yearly(from: .init(12, 1), to: .init(12, 26), name: "christmas", calendar: cal)
        ], fallbackName: "default", calendar: cal))
        clock.simulatedDate = d(2026, 12, 24)
        XCTAssertEqual(clock.currentName, "christmas")
        clock.simulatedDate = d(2026, 7, 1)
        XCTAssertEqual(clock.currentName, "default")
    }
}

private enum TimeOfDayHelper {
    static func at(_ hour: Int, _ minute: Int) -> ImageSchedulerItem.TimeOfDay { .init(hour, minute) }
}
