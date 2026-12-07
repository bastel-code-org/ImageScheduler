//
//  SwiftUIExample.swift
//  ImageScheduler Example
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//
//  Drop this view into any SwiftUI app (macOS 12+ / iOS 15+).
//

import SwiftUI
import ImageScheduler

struct SwiftUIExample: View {
    private let scheduler = ImageScheduler(items: [
        .daily(from: 6, to: 20, name: "sun"),
        .daily(from: 20, to: 6, name: "moon"),
        .yearly(from: .init(11, 1), to: .init(11, 30), name: "cloud", priority: 1)
    ])

    @State private var testDate: Date?

    var body: some View {
        VStack(spacing: 16) {
            ScheduledImage(scheduler, date: testDate)
                .frame(width: 300, height: 300)

            ScheduledView(scheduler, date: testDate) { item in
                Text(item.map { "Active: \($0.name)" } ?? "Nothing scheduled")
            }

            HStack {
                Button("Now") { testDate = nil }
                Button("Christmas Eve, 22:00") {
                    testDate = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 22))
                }
                Button("November, noon") {
                    testDate = Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 15, hour: 12))
                }
            }
        }
        .padding()
    }
}
