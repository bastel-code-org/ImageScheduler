//
//  ViewController.swift
//  ImageScheduler Example
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

import Cocoa
import ImageScheduler

class ViewController: NSViewController {

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 600, height: 600))
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        let scheduler = ImageScheduler(items: [
            .daily(from: 6, to: 20, name: "sun"),
            .daily(from: 20, to: 6, name: "moon"),
            // in November clouds win over sun and moon
            .yearly(from: .init(11, 1), to: .init(11, 30), name: "cloud", priority: 1)
        ])

        let imageView = ImageSchedulerView(frame: NSRect(x: 50, y: 50, width: 500, height: 500),
                                           scheduler: scheduler)
        imageView.imageScaling = .scaleProportionallyUpOrDown
        view.addSubview(imageView)
    }
}
