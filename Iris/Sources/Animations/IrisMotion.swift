import CoreGraphics
import Parallaxer

/// One continuous page coordinate drives both the aperture and the contact sheet.
/// Depth is a second, independent track for pulling the loupe out of a portrait.
struct IrisMotion {
    typealias Track = ParallaxTransform<CGFloat>

    let book: PhotoBookAnimation
    let lower: Int
    let upper: Int
    let turn: Track
    let depth: Track
    let reduced: Bool

    init(page: CGFloat, count: Int, depth: CGFloat, reduced: Bool) {
        let position = min(max(page, 0), CGFloat(count - 1))
        book = PhotoBookAnimation(page: position, pageCount: count)
        lower = Int(position)
        upper = min(lower + 1, count - 1)
        turn = book.pages?.window(CGFloat(lower), CGFloat(lower + 1))
            ?? Track(interval: .unit, parallaxValue: 0)
        self.depth = Track(interval: .unit, parallaxValue: depth).morph(with: .clampToUnitInterval)
        self.reduced = reduced
    }

    // Three independently timed glass rings. Reversing a swipe retraces the exact path.
    var outer: Track { turn.window(0, 0.84).morph(with: .easeInOut) }
    var middle: Track { turn.window(0.10, 0.94).morph(with: .easeInOut) }
    var inner: Track { turn.window(0.22, 1).morph(with: .easeInOut) }
    var pulse: Track { turn.morph(with: .oscillate(numberOfTimes: 1)) }
    var registration: Track { turn.window(0.08, 0.76).morph(with: .easeInOut) }
    var alignment: Track { reduced ? turn : registration }
    var lens: Track { depth.window(0, 0.9).morph(with: .easeInOut) }
    var caption: Track { depth.window(0.32, 1).morph(with: .easeInOut) }
    var strip: Track { depth.window(0, 0.5).morph(with: .easeInOut) }

    func titleOpacity(_ index: Int) -> Double {
        index == lower ? 1 - turn.window(0.04, 0.48).position : turn.window(0.52, 0.96).position
    }

    func emphasis(_ index: Int) -> Track {
        let center = CGFloat(index)
        return book.pages?.window(center - 1, center + 1).morph(with: .oscillate(numberOfTimes: 1))
            ?? Track(interval: .unit, parallaxValue: 1)
    }
}

extension ParallaxTransform where ValueType == CGFloat {
    /// Rebase to unit coordinates after focus so windows can themselves be subdivided.
    func window(_ start: CGFloat, _ end: CGFloat) -> Self {
        let range = try! ParallaxInterval(from: start, to: end)
        return focus(on: range).morph(with: .clampToUnitInterval).relate(to: .unit)
    }

    func point(from start: CGPoint, to end: CGPoint) -> CGPoint {
        guard let range = try? ParallaxInterval(from: start, to: end) else { return start }
        return relate(to: range).parallaxValue()
    }
}
