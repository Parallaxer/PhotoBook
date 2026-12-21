import SwiftUI

struct InfinitePageView: View {
    let book: PhotoBookAnimation
    let pageCount: Int

    var body: some View {
        let count = InfinitePageAnimation.dotCount(for: pageCount)
        if count > 0 {
            let diameter = 2 * floor(90 / CGFloat(count))
            let indicator = InfinitePageAnimation.indicator(for: book, dotCount: count)

            ZStack {
                ForEach(0..<count, id: \.self) { index in
                    let dot = InfinitePageAnimation.waypoint(index: index, count: count, indicator: indicator)

                    Circle()
                        .fill(Color.white.opacity(0.5))
                        .scaleEffect(dot.appearance.scale)
                        .opacity(dot.appearance.opacity)
                        .offset(x: dot.slot * diameter)
                }

                Circle()
                    .fill(Color.white)
                    .scaleEffect(indicator.scale)
                    .offset(x: indicator.cursor * diameter)
            }
            .frame(width: diameter, height: diameter)
            .frame(width: 180, height: 30, alignment: .leading)
            .accessibilityHidden(true)
        }
    }
}
