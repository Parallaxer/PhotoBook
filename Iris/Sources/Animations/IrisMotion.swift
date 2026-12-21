import CoreGraphics
import Parallaxer

/// One continuous page coordinate drives both the aperture and the contact sheet.
/// Depth is a second, independent track for pulling the loupe out of a portrait.
struct IrisMotion {
    let book: PhotoBookAnimation
    let lower: Int
    let upper: Int
    let turn: ParallaxProgress
    let depth: ParallaxProgress
    let reduced: Bool

    init(page: CGFloat, count: Int, depth: CGFloat, reduced: Bool) {
        let last = max(0, count - 1)
        let position = min(max(page, 0), CGFloat(last))
        book = PhotoBookAnimation(page: position, pageCount: count)
        lower = Int(position)
        upper = min(lower + 1, last)
        turn = book.pages?.pageWindow(CGFloat(lower), CGFloat(lower + 1))
            ?? ParallaxProgress(position: 0)
        self.depth = ParallaxProgress(position: Double(depth)).morph(with: .clampToUnitInterval)
        self.reduced = reduced
    }

    // Three independently timed glass rings. Reversing a swipe retraces the exact path.
    var outer: ParallaxProgress { turn.timed(0, 0.84).morph(with: .easeInOut) }
    var middle: ParallaxProgress { turn.timed(0.10, 0.94).morph(with: .easeInOut) }
    var inner: ParallaxProgress { turn.timed(0.22, 1).morph(with: .easeInOut) }
    var pulse: ParallaxProgress { turn.morph(with: .oscillate(numberOfTimes: 1)) }
    var registration: ParallaxProgress { turn.timed(0.08, 0.76).morph(with: .easeInOut) }
    var alignment: ParallaxProgress { reduced ? turn : registration }
    var lens: ParallaxProgress { depth.timed(0, 0.9).morph(with: .easeInOut) }
    var caption: ParallaxProgress { depth.timed(0.32, 1).morph(with: .easeInOut) }
    var strip: ParallaxProgress { depth.timed(0, 0.5).morph(with: .easeInOut) }

    func titleOpacity(_ index: Int) -> Double {
        index == lower ? 1 - turn.timed(0.04, 0.48).position : turn.timed(0.52, 0.96).position
    }

    func emphasis(_ index: Int) -> ParallaxProgress {
        let center = CGFloat(index)
        return book.pages?.pageWindow(center - 1, center + 1).morph(with: .oscillate(numberOfTimes: 1))
            ?? ParallaxProgress(position: 1)
    }
}

private extension ParallaxTransform where ValueType == CGFloat {
    // Book coordinates are in pages. Nested timing windows use unit progress.
    func pageWindow(_ start: CGFloat, _ end: CGFloat) -> ParallaxProgress {
        guard let bounds = ParallaxInterval(from: start, to: end) else {
            return ParallaxProgress(position: 0)
        }
        return focus(on: bounds).progress.morph(with: .clampToUnitInterval)
    }
}

private extension ParallaxProgress {
    func timed(_ start: Double, _ end: Double) -> Self {
        guard let bounds = ParallaxInterval(from: start, to: end) else {
            return Self(position: 0)
        }
        return window(bounds).morph(with: .clampToUnitInterval)
    }
}
