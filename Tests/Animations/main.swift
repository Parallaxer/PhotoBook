import Foundation
import Parallaxer

func check<T: BinaryFloatingPoint>(_ actual: T, _ expected: T, line: UInt = #line) {
    precondition(abs(actual - expected) < 1e-8, "Line \(line): expected \(expected), got \(actual)")
}

func check(_ actual: Appearance, _ expected: Appearance, line: UInt = #line) {
    check(actual.scale, expected.scale, line: line)
    check(actual.opacity, expected.opacity, line: line)
}

let photo = PhotoBookItemAnimation()
photo.update(distanceInPages: 0)
check(photo.appearance, Appearance(scale: 1, opacity: 1))
photo.update(distanceInPages: 0.5)
check(photo.appearance, Appearance(scale: 0.925, opacity: 0.75))
photo.update(distanceInPages: 1)
check(photo.appearance, Appearance(scale: 0.85, opacity: 0.5))

// Feed the same swipe to UIKit in points and to SwiftUI in local page coordinates.
for count in [1, 2, 3, 4, 5, 6, 10, 12, 25] {
    let dots = min(count, 5)
    let width: CGFloat = 390
    let range = try? ParallaxInterval(from: 0, to: width * CGFloat(count - 1))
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
print("PhotoBook animation checks passed.")
