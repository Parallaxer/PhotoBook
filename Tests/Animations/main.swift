import Foundation
import Parallaxer
import ParallaxerRxSwift
import RxSwift

func check<T: BinaryFloatingPoint>(_ actual: T, _ expected: T, line: UInt = #line) {
    precondition(abs(actual - expected) < 1e-8, "Line \(line): expected \(expected), got \(actual)")
}

func check(_ actual: Appearance, _ expected: Appearance, line: UInt = #line) {
    check(actual.scale, expected.scale, line: line)
    check(actual.opacity, expected.opacity, line: line)
}

// UIKit may lose its viewport during layout. The next valid width reuses the latest offset.
let widths = BehaviorSubject<CGFloat>(value: 100)
let offsets = BehaviorSubject<CGFloat>(value: 20)
var positions = [Double?]()
let subscription = offsets
    .parallax(whenAvailable: widths.map { ParallaxInterval(from: 0, to: $0) })
    .subscribe(onNext: { positions.append($0?.position) })
widths.onNext(0)
widths.onNext(200)
widths.onNext(0)
offsets.onNext(60)
widths.onNext(200)
subscription.dispose()
precondition(positions == [0.2, nil, 0.1, nil, nil, 0.3])

let photo = PhotoBookItemAnimation()
photo.update(distanceInPages: 0)
check(photo.appearance, Appearance(scale: 1, opacity: 1))
photo.update(distanceInPages: 0.5)
check(photo.appearance, Appearance(scale: 0.925, opacity: 0.75))
photo.update(distanceInPages: 1)
check(photo.appearance, Appearance(scale: 0.85, opacity: 0.5))

// Feed the same swipe to UIKit in points and to SwiftUI in local page coordinates.
for count in [1, 2, 3, 4, 5, 6, 10, 12, 25] {
    let dots = InfinitePageAnimation.dotCount(for: count)
    precondition(dots == min(count, 5))
    let width: CGFloat = 390
    let range = ParallaxInterval(from: 0, to: width * CGFloat(count - 1))
    for step in -50...((count - 1) * 100 + 50) {
        let page = CGFloat(step) / 100
        let book = range.map {
            PhotoBookAnimation(scroll: ParallaxTransform(interval: $0, parallaxValue: width * page), pageCount: count)
        } ?? PhotoBookAnimation(page: 0, pageCount: count)
        let swiftUI = PhotoBookAnimation(page: page, pageCount: count)
        let selected = min(max(Int(page.rounded()), 0), count - 1)
        precondition(book.visiblePhotoIndex == selected)
        precondition(swiftUI.visiblePhotoIndex == selected)

        if count > 1 {
            for index in max(0, selected - 1)...min(count - 1, selected + 1) {
                let distance = CGFloat(index) - page
                photo.update(distanceInPages: distance)
                check(book.photo(at: index), photo.appearance)
            }
        }

        let indicator = InfinitePageAnimation.indicator(for: book, dotCount: dots)
        let reference = InfinitePageAnimation.indicator(for: swiftUI, dotCount: dots)
        check(indicator.scale, reference.scale)
        check(indicator.cursor, reference.cursor)
        check(indicator.scroll, reference.scroll)
        for index in 0..<dots {
            let dot = InfinitePageAnimation.waypoint(index: index, count: dots, indicator: indicator)
            let expected = InfinitePageAnimation.waypoint(index: index, count: dots, indicator: reference)
            check(dot.slot, expected.slot)
            check(dot.appearance, expected.appearance)
        }
    }
}

// In the ten-photo demo the cursor pauses in the middle while dots wrap underneath it.
func indicator(at page: CGFloat) -> IndicatorEffect {
    InfinitePageAnimation.indicator(for: PhotoBookAnimation(page: page, pageCount: 10), dotCount: 5)
}
check(indicator(at: 0).scale, 0.6)
check(indicator(at: 0.5).scale, 1)
check(indicator(at: 1).cursor, 1)
check(indicator(at: 3).cursor, 2)
check(indicator(at: 3).scroll, 1)
check(indicator(at: 9).cursor, 4)
let wrapped = InfinitePageAnimation.waypoint(index: 0, count: 5, indicator: indicator(at: 3))
check(wrapped.slot, 4)
check(wrapped.appearance, Appearance(scale: 0.25, opacity: 0.5))

// Verify the drawer's delay, paging lock and bounce.
for step in -20...120 {
    let progress = CGFloat(step) / 100
    let drawer = PhotoInfoAnimation().drawer(offset: progress * 844, height: 844)
    precondition(drawer.isPagingEnabled == (step == 0))
    check(drawer.height, 128 * max(0, (progress - 0.25) / 0.75))
    check(drawer.book.scale, 1 - 0.1 * progress)
    check(drawer.book.opacity, 1 - 0.25 * Double(progress))
}
// Iris uses the same positions for swipes, taps and scrubbing in either direction.
for step in -10...410 {
    let page = CGFloat(step) / 100
    let frame = IrisMotion(page: page, count: 5, depth: 0, reduced: false)
    precondition((0..<5).contains(frame.lower) && (0..<5).contains(frame.upper))
    precondition(frame.outer.position >= frame.middle.position && frame.middle.position >= frame.inner.position)
    // The expanding contact prints must always fill exactly one strip.
    check((0..<5).reduce(CGFloat.zero) { $0 + CGFloat(frame.emphasis($1).position) }, 1)
    if step.isMultiple(of: 100) {
        check(frame.pulse.position, 0)
        check(frame.emphasis(step / 100).position, 1)
    }
}
let midTurn = IrisMotion(page: 1.5, count: 5, depth: 0.25, reduced: false)
check(midTurn.turn.value(from: CGPoint(x: 10, y: 15), to: CGPoint(x: 60, y: 0)).x, 35)
check(midTurn.alignment.value(from: CGPoint.zero, to: .zero).x, 0)
check(midTurn.pulse.position, 1)
check(midTurn.caption.position, 0)
let opened = IrisMotion(page: 4, count: 5, depth: 1, reduced: false)
check(opened.lens.position, 1)
check(opened.caption.position, 1)
check(opened.strip.position, 1)
for count in [0, 1] {
    let book = PhotoBookAnimation(page: 0, pageCount: count)
    precondition(book.pages == nil && book.visiblePhotoIndex == 0)
    check(book.photo(at: 0), Appearance())
}
for delta: CGFloat in [-1e-6, 0, 1e-12, 1e-6] {
    let effect = IndicatorEffect(scroll: 0.5 + delta)
    let dot = InfinitePageAnimation.waypoint(index: 0, count: 5, indicator: effect)
    check(dot.slot, delta > 1e-10 ? 4.5 - delta : -0.5 - delta)
}
check(midTurn.turn.position, 0.5)
let reduced = IrisMotion(page: 1.5, count: 5, depth: 0, reduced: true)
check(reduced.alignment.position, 0.5)
check(PhotoInfoAnimation().drawer(offset: 20, height: 0).height, 0)
check(PhotoInfoAnimation().drawer(offset: 625, height: 1000).height, 64)
print("PhotoBook animation checks passed.")
