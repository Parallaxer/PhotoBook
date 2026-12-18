import CoreGraphics
import Parallaxer

struct Appearance: Equatable {
    var scale: CGFloat = 1
    var opacity: Double = 1
}

/// Horizontal travel in pages, including the bounce beyond the first and last photos.
struct PhotoBookAnimation {
    let pages: ParallaxTransform<CGFloat>?

    init(scroll: ParallaxTransform<CGFloat>, pageCount: Int) {
        pages = Self.pageInterval(pageCount).map { scroll.relate(to: $0) }
    }

    init(page: CGFloat, pageCount: Int) {
        pages = Self.pageInterval(pageCount).map { ParallaxTransform(interval: $0, parallaxValue: page) }
    }

    private static func pageInterval(_ count: Int) -> ParallaxInterval<CGFloat>? {
        guard count > 1 else { return nil }
        return try? ParallaxInterval(from: 0, to: CGFloat(count - 1))
    }

    var visiblePhotoIndex: Int {
        // Clamp only the selection. The animation still follows the scroll view past the ends.
        guard let pages = pages else { return 0 }
        let page = pages.morph(with: .clampToUnitInterval).parallaxValue()
        // Normalizing and restoring page units can put an exact midpoint one ULP below the tie.
        return Int(page.nextUp.rounded())
    }

    func photo(at index: Int) -> Appearance {
        // Focusing in page units is equivalent to focusing one item width in the whole book.
        guard let pages = pages,
              let item = try? ParallaxInterval(from: CGFloat(index), to: CGFloat(index) + 1)
        else { return Appearance() }
        return Self.appearance(for: pages.focus(on: item))
    }

    /// SwiftUI measures each photo directly. UIKit gets the same local transform from the layout.
    static func appearance(for item: ParallaxTransform<CGFloat>) -> Appearance {
        // Cover the trip from one page offscreen (-1), through the center (0), to the other side (1).
        // One oscillation makes the fade and scale symmetric about the center.
        let visibility = item.relate(to: .unit)
            .focus(on: .visiblePage)
            .morph(with: .clampToUnitInterval)
            .morph(with: .oscillate(numberOfTimes: 1))

        return Appearance(
            scale: visibility.value(from: 0.85, to: 1),
            opacity: Double(visibility.value(from: 0.5, to: 1)))
    }
}

extension ParallaxInterval where ValueType == CGFloat {
    // These fixed ranges always have distinct endpoints.
    static var unit: Self { try! Self(from: 0, to: 1) }
    fileprivate static var visiblePage: Self { try! Self(from: -1, to: 1) }
}

extension ParallaxTransform where ValueType == CGFloat {
    func value(from start: CGFloat, to end: CGFloat) -> CGFloat {
        guard let interval = try? ParallaxInterval(from: start, to: end) else { return start }
        return relate(to: interval).parallaxValue()
    }
}
