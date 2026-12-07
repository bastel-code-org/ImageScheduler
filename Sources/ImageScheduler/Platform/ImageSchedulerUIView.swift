//
//  ImageSchedulerUIView.swift
//  ImageScheduler
//
//  Created by Torsten Hofmann.
//  Copyright © 2025–2026 Bastel & Code. MIT License.
//

#if canImport(UIKit) && !os(watchOS)
import UIKit
import Combine

/// UIKit counterpart of `ImageSchedulerView` for iOS / iPadOS.
@MainActor
open class ImageSchedulerUIView: UIView {

    public let clock: ImageSchedulerClock

    /// Bundle for named images. `nil` = main bundle / asset catalog.
    public var bundle: Bundle? { didSet { updateImage(animated: false) } }

    /// Custom loader, e.g. for images from disk. Return `nil` to fall back to the default lookup.
    public var imageProvider: ((String) -> UIImage?)? { didSet { updateImage(animated: false) } }

    /// Cross-fade duration when the image changes. 0 = no animation.
    public var crossfadeDuration: TimeInterval = 0.35

    public var imageContentMode: UIView.ContentMode {
        get { imageView.contentMode }
        set { imageView.contentMode = newValue }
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

    private let imageView = UIImageView()
    private var subscription: AnyCancellable?

    public convenience init(frame: CGRect, items: [ImageSchedulerItem]) {
        self.init(frame: frame, scheduler: ImageScheduler(items: items))
    }

    public init(frame: CGRect, scheduler: ImageScheduler, bundle: Bundle? = nil) {
        clock = ImageSchedulerClock(scheduler: scheduler)
        self.bundle = bundle
        super.init(frame: frame)

        imageView.frame = bounds
        imageView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        imageView.contentMode = .scaleAspectFit
        imageView.clipsToBounds = true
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
        guard animated, crossfadeDuration > 0 else {
            imageView.image = image
            return
        }
        UIView.transition(with: imageView, duration: crossfadeDuration,
                          options: [.transitionCrossDissolve, .allowUserInteraction]) {
            self.imageView.image = image
        }
    }

    private func loadImage(_ name: String) -> UIImage? {
        if let custom = imageProvider?(name) { return custom }
        return UIImage(named: name, in: bundle, compatibleWith: nil)
    }
}
#endif
