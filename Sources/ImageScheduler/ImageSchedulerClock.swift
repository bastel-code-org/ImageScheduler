//
//  ImageSchedulerClock.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

import Foundation
import Combine
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Keeps the current item up to date without polling.
///
/// A single timer fires exactly at the next change (no minute timer).
/// Clock changes, time zone changes, day changes and waking from sleep
/// trigger an immediate refresh.
///
/// ```swift
/// @StateObject var clock = ImageSchedulerClock(scheduler: scheduler)
/// Image(clock.currentName ?? "placeholder")
/// ```
@MainActor
public final class ImageSchedulerClock: ObservableObject {

    @Published public var scheduler: ImageScheduler {
        didSet { refresh() }
    }

    /// Fixed date for tests, previews or a "simulate date" menu. `nil` = real time.
    @Published public var simulatedDate: Date? = nil {
        didSet { refresh() }
    }

    @Published public private(set) var currentItem: ImageSchedulerItem? = nil
    @Published public private(set) var currentName: String? = nil

    /// The date all decisions are based on.
    public var now: Date { simulatedDate ?? Date() }

    private let resources = ClockResources()

    public init(scheduler: ImageScheduler) {
        self.scheduler = scheduler
        refresh()
        observeSystemChanges()
    }

    /// Re-evaluates the current item and reschedules the timer.
    public func refresh() {
        let date = now
        let item = scheduler.activeItem(at: date)
        if item != currentItem { currentItem = item }
        let name = item?.name ?? scheduler.fallbackName
        if name != currentName { currentName = name }
        scheduleTimer(after: date)
    }

    private func scheduleTimer(after date: Date) {
        resources.timer?.invalidate()
        resources.timer = nil
        // With a simulated date nothing moves on by itself.
        guard simulatedDate == nil, let next = scheduler.nextChange(after: date) else { return }
        let newTimer = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        newTimer.tolerance = 0.1
        RunLoop.main.add(newTimer, forMode: .common)
        resources.timer = newTimer
    }

    private func observeSystemChanges() {
        var names: [(NotificationCenter, Notification.Name)] = [
            (.default, .NSSystemClockDidChange),
            (.default, .NSSystemTimeZoneDidChange),
            (.default, .NSCalendarDayChanged)
        ]
        #if os(macOS)
        names.append((NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification))
        #elseif os(iOS) || os(tvOS) || os(visionOS)
        names.append((.default, UIApplication.significantTimeChangeNotification))
        names.append((.default, UIApplication.willEnterForegroundNotification))
        #endif

        for (center, name) in names {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            }
            resources.observers.append((center, token))
        }
    }
}

/// Owns timer and notification tokens and cleans them up when the clock goes away
/// (keeps the main-actor class free of a non-isolated deinit).
private final class ClockResources {
    var timer: Timer?
    var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []

    deinit {
        timer?.invalidate()
        for observer in observers {
            observer.center.removeObserver(observer.token)
        }
    }
}
