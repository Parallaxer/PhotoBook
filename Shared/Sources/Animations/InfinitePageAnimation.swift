import CoreGraphics
import Parallaxer

/// Horizontal distances are in waypoint diameters so neither renderer needs to measure its dots.
struct IndicatorEffect {
    var scroll: CGFloat = 0
    var cursor: CGFloat = 0
    var scale: CGFloat = 0.6
}

struct Waypoint {
    let slot: CGFloat
    let appearance: Appearance
}

enum InfinitePageAnimation {
    static func dotCount(for pageCount: Int) -> Int {
        min(pageCount, 5)
    }

    /// The cursor moves to the center, the waypoints scroll past it, then it moves to the last dot.
    /// For ten pages and five dots these three intervals are [0, 2], [2, 7], and [7, 9].
    static func indicator(for book: PhotoBookAnimation, dotCount: Int) -> IndicatorEffect {
        guard let travel = book.pages, dotCount > 0 else { return IndicatorEffect() }
        let lastPage = travel.interval.to
        let lastDot = CGFloat(dotCount - 1)
        let center = CGFloat(dotCount / 2)
        let extra = lastPage - lastDot

        let left = travel.focused(from: 0, to: center)
        let wrapping = travel.focused(from: center, to: center + extra)
        let right = travel.focused(from: center + extra, to: lastPage)

        // Only the slide is bounded. The cursor also pulses during scroll view bounce.
        let pulse = travel.morph(with: .oscillate(numberOfTimes: Double(lastPage)))
        let firstToCenter = left?.progress.value(from: 0, to: center) ?? 0
        let centerToLast = right?.progress.value(from: 0, to: lastDot - center) ?? 0
        return IndicatorEffect(
            scroll: wrapping?.progress.value(from: 0, to: extra) ?? 0,
            cursor: firstToCenter + centerToLast,
            scale: pulse.progress.value(from: 0.6, to: 1))
    }

    static func waypoint(index: Int, count: Int, indicator: IndicatorEffect) -> Waypoint {
        let halfWidth = CGFloat(count / 2)
        guard let strip = ParallaxInterval<CGFloat>(from: -0.5, to: CGFloat(count) - 0.5),
              let squaredDistance = ParallaxInterval<CGFloat>(from: 0, to: halfWidth * halfWidth)
        else { return Waypoint(slot: 0, appearance: Appearance(scale: 0.6, opacity: 0.75)) }

        // Wrap each waypoint at the strip's edge, half a diameter past the last center.
        let slot = ParallaxTransform(interval: strip, parallaxValue: CGFloat(index) - indicator.scroll)
            .morph(with: .wrapWaypoint)
            .parallaxValue()
        let distance = slot - indicator.cursor
        let falloff = ParallaxTransform(interval: squaredDistance, parallaxValue: distance * distance)
            .morph(with: .clampToUnitInterval)
        let appearance = Appearance(
            scale: falloff.progress.value(from: 0.6, to: 0.25),
            opacity: falloff.progress.value(from: 0.75, to: 0.5))
        return Waypoint(slot: slot, appearance: appearance)
    }
}

private extension PositionCurve {
    static let wrapWaypoint = PositionCurve.custom { position in
        let fraction = position - position.rounded(.down)
        // A rounding error at the seam would put the dot on the opposite edge for one frame.
        return 1 - fraction < 1e-10 ? 0 : fraction
    }
}

private extension ParallaxTransform where ValueType == CGFloat {
    // Short books have no wrapping interval and may have no right edge.
    func focused(from start: CGFloat, to end: CGFloat) -> Self? {
        guard let interval = ParallaxInterval(from: start, to: end) else { return nil }
        return focus(on: interval).morph(with: .clampToUnitInterval)
    }
}
