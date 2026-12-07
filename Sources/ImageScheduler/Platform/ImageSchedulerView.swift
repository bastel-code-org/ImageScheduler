//
//  ImageSchedulerView.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

#if os(macOS)
import AppKit
import Combine

/// AppKit view that shows the image of the active item. Source compatible with 1.0:
/// `ImageSchedulerView(frame: rect, items: items)` still works.
///
/// New in 1.1: exact switching (no minute polling), cross-fade, fallback image,
/// custom image loading and a simulated date.
@MainActor
open class ImageSchedulerView: NSView {

    public let clock: ImageSchedulerClock

    /// Bundle for named images. `nil` = main bundle / asset catalog.
    public var bundle: Bundle? { didSet { updateImage(animated: false) } }

    /// Custom loader, e.g. for images from disk. Return `nil` to fall back to the default lookup.
    public var imageProvider: ((String) -> NSImage?)? { didSet { updateImage(animated: false) } }

    /// Cross-fade duration when the image changes. 0 = no animation.
    public var crossfadeDuration: TimeInterval = 0.35

    public var imageScaling: NSImageScaling {
        get { imageView.imageScaling }
        set { imageView.imageScaling = newValue }
    }

    public var scheduler: ImageScheduler {
        get { clock.scheduler }
        set { clock.scheduler = newValue }
    }

    /// Fixed date for testing. `nil` = real time.
    public var simulatedDate: Date? {
        get { clock.simulatedDate }
        set { clock.simulatedDate = newValue }
    }

    private let imageView = NSImageView()
    private var subscription: AnyCancellable?

    public convenience init(frame: CGRect, items: [ImageSchedulerItem]) {
        self.init(frame: frame, scheduler: ImageScheduler(items: items))
    }

    public init(frame: CGRect, scheduler: ImageScheduler, bundle: Bundle? = nil) {
        clock = ImageSchedulerClock(scheduler: scheduler)
        self.bundle = bundle
        super.init(frame: frame)

        wantsLayer = true
        imageView.frame = bounds
        imageView.autoresizingMask = [.width, .height]
        imageView.wantsLayer = true
        addSubview(imageView)

        updateImage(animated: false)
        subscription = clock.$currentName
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] _ in
                Task { @MainActor in self?.updateImage(animated: true) }
            }
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported – use init(frame:scheduler:)")
    }

    /// Reloads the image (e.g. after replacing files on disk).
    public func reloadImage() {
        updateImage(animated: false)
    }

    private func updateImage(animated: Bool) {
        let image = clock.currentName.flatMap(loadImage)
        if animated, crossfadeDuration > 0, let layer = imageView.layer {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = crossfadeDuration
            layer.add(fade, forKey: "imageSchedulerFade")
        }
        imageView.image = image
    }

    private func loadImage(_ name: String) -> NSImage? {
        if let custom = imageProvider?(name) { return custom }
        if let bundle, bundle != .main { return bundle.image(forResource: name) }
        return NSImage(named: name)
    }
}
#endif
