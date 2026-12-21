import CoreGraphics
import Parallaxer

struct DrawerEffect {
    var book = Appearance()
    var height: CGFloat = 0
    var isPagingEnabled = true
}

/// The book recedes immediately. The drawer follows after a quarter of the vertical drag.
struct PhotoInfoAnimation {
    private static let revealInterval = ParallaxInterval<Double>(from: 0.25, to: 1)!
    var maxDrawerLength: CGFloat = 128

    func drawer(offset: CGFloat, height: CGFloat) -> DrawerEffect {
        guard offset.isFinite, height.isFinite, height > 0,
              let interval = ParallaxInterval(from: 0, to: height) else {
            return DrawerEffect()
        }
        return drawer(for: ParallaxTransform(interval: interval, parallaxValue: offset))
    }

    func drawer(for interaction: ParallaxTransform<CGFloat>) -> DrawerEffect {
        let visibility = interaction.progress
        // The scroll view can bounce. Preserve that extra travel for the fade and scale.
        let reveal = visibility.window(Self.revealInterval)
        return DrawerEffect(
            book: Appearance(
                scale: visibility.value(from: 1, to: 0.9),
                opacity: visibility.value(from: 1, to: 0.75)),
            height: max(0, reveal.value(from: 0, to: maxDrawerLength)),
            isPagingEnabled: visibility.position == 0)
    }
}
