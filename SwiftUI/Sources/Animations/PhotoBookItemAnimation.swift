import Combine
import CoreGraphics
import Parallaxer

final class PhotoBookItemAnimation: ObservableObject {
    @Published private(set) var appearance = Appearance()
    private let distance = PassthroughSubject<CGFloat, Never>()

    init() {
        // The page moves left as the collection view's content offset increases.
        distance
            .parallax(over: .interval(from: 0, to: -1))
            .map(PhotoBookAnimation.appearance(for:))
            .replaceError(with: Appearance())
            .removeDuplicates()
            .assign(to: &$appearance)
    }

    func update(distanceInPages: CGFloat) {
        distance.send(distanceInPages)
    }
}
