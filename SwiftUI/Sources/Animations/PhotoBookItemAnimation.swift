import Combine
import CoreGraphics
import Parallaxer
import ParallaxerCombine

final class PhotoBookItemAnimation: ObservableObject {
    private static let page = ParallaxInterval<CGFloat>(from: 0, to: -1)!
    @Published private(set) var appearance = Appearance()
    private let distance = PassthroughSubject<CGFloat, Never>()

    init() {
        // The page moves left as the collection view's content offset increases.
        distance
            .parallax(over: Self.page)
            .map(PhotoBookAnimation.appearance(for:))
            .removeDuplicates()
            .assign(to: &$appearance)
    }

    func update(distanceInPages: CGFloat) {
        distance.send(distanceInPages)
    }
}
