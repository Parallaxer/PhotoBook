import UIKit

@IBDesignable
public final class InfinitePageView: UIView {
    @IBInspectable public var numberOfPages: Int = 0 {
        didSet { buildUI() }
    }

    /// An odd number keeps the middle waypoint at the center of the view.
    @IBInspectable public var maxNumberOfWaypoints: Int = 5 {
        didSet { buildUI() }
    }

    private var waypoints: [UIView] = []
    private let cursor = UIView()
    private var book = PhotoBookAnimation(page: 0, pageCount: 0)

    public override func awakeFromNib() {
        super.awakeFromNib()
        buildUI()
    }

    private func buildUI() {
        waypoints.forEach { $0.removeFromSuperview() }
        let count = max(0, min(numberOfPages, maxNumberOfWaypoints))
        waypoints = (0..<count).map { _ in
            let view = UIView()
            view.backgroundColor = UIColor(white: 1, alpha: 0.5)
            addSubview(view)
            return view
        }
        cursor.backgroundColor = .white
        cursor.isHidden = count == 0
        addSubview(cursor)
        setNeedsLayout()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        guard !waypoints.isEmpty else { return }

        let radius = floor(bounds.width / CGFloat(waypoints.count) / 2)
        for circle in waypoints + [cursor] {
            circle.bounds.size = CGSize(width: 2 * radius, height: 2 * radius)
            circle.layer.cornerRadius = radius
        }
        display(book)
    }

    func display(_ book: PhotoBookAnimation) {
        self.book = book
        let diameter = cursor.bounds.width
        let indicator = InfinitePageAnimation.indicator(for: book, dotCount: waypoints.count)
        cursor.center = CGPoint(x: (indicator.cursor + 0.5) * diameter, y: bounds.midY)
        cursor.transform = CGAffineTransform(scaleX: indicator.scale, y: indicator.scale)

        for (index, view) in waypoints.enumerated() {
            let dot = InfinitePageAnimation.waypoint(index: index, count: waypoints.count, indicator: indicator)
            view.center = CGPoint(x: (dot.slot + 0.5) * diameter, y: bounds.midY)
            view.transform = CGAffineTransform(scaleX: dot.appearance.scale, y: dot.appearance.scale)
            view.alpha = CGFloat(dot.appearance.opacity)
        }
    }
}
