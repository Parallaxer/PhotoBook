import Parallaxer
import ParallaxerRxSwift
import RxCocoa
import RxRelay
import RxSwift
import UIKit

private let kPhotoBookCellID = "PhotoBookCell"

final class PhotoBookViewController: UIViewController, UICollectionViewDelegate {
    @IBOutlet private var collectionView: UICollectionView!
    @IBOutlet private var infinitePageView: InfinitePageView!
    @IBOutlet private var photoInfoView: PhotoInfoView!
    @IBOutlet private var photoInfoHeightConstraint: NSLayoutConstraint!

    private let photos = PhotoInfo.defaultPhotos
    private let disposeBag = DisposeBag()
    private let viewport = BehaviorRelay<CGSize>(value: .zero)

    private static func bounds(_ span: CGFloat) -> ParallaxInterval<CGFloat>? {
        guard span.isFinite, span > 0 else { return nil }
        return ParallaxInterval(from: 0, to: span)
    }

    /// Share a single scroll transform with the cells, selection and page indicator.
    private lazy var paging: Observable<PhotoBookAnimation> = {
        let count = photos.count
        guard count > 1 else { return .just(PhotoBookAnimation(page: 0, pageCount: count)) }

        // Each photo fills one page, with no gap between pages.
        let ranges = viewport.map { Self.bounds($0.width * CGFloat(count - 1)) }

        return collectionView.rx.contentOffset
            .map { $0.x }
            .parallax(whenAvailable: ranges)
            .map { transform in
                transform.map { PhotoBookAnimation(scroll: $0, pageCount: count) }
                    ?? PhotoBookAnimation(page: 0, pageCount: count)
            }
            .share(replay: 1)
    }()

    private let verticalInteractionView = UIScrollView()

    override func viewDidLoad() {
        super.viewDidLoad()
        infinitePageView.configure(pageCount: photos.count)
        collectionView.reloadData()
        setUpPhotoBookInteraction()
        setUpPhotoInfoInteraction()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let size = collectionView.bounds.size
        guard size != viewport.value else { return }
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
            if viewport.value != .zero { viewport.accept(.zero) }
            return
        }
        let previous = verticalInteractionView.frame.size

        // Keep the same progress when the viewport changes size.
        let progress = previous.height > 0 ? verticalInteractionView.contentOffset.y / previous.height : 0
        verticalInteractionView.frame.size.height = size.height
        verticalInteractionView.contentSize = CGSize(width: size.width, height: size.height * 2)
        viewport.accept(size)
        verticalInteractionView.contentOffset.y = size.height * progress
    }

    override var prefersStatusBarHidden: Bool { true }

    private func setUpPhotoBookInteraction() {
        paging.map { $0.visiblePhotoIndex }
            .distinctUntilChanged()
            .subscribe(onNext: { [weak self] index in
                guard let self = self, self.photos.indices.contains(index) else { return }
                self.photoInfoView.populate(withPhotoInfo: self.photos[index])
            })
            .disposed(by: disposeBag)

        paging.subscribe(onNext: { [weak self] book in
            self?.infinitePageView.display(book)
        })
        .disposed(by: disposeBag)
    }

    private func setUpPhotoInfoInteraction() {
        verticalInteractionView.isPagingEnabled = true
        verticalInteractionView.showsVerticalScrollIndicator = false
        verticalInteractionView.showsHorizontalScrollIndicator = false
        view.addGestureRecognizer(verticalInteractionView.panGestureRecognizer)
        view.addSubview(verticalInteractionView)

        let animation = PhotoInfoAnimation()
        let ranges = viewport.map { Self.bounds($0.height) }
        verticalInteractionView.rx.contentOffset
            .map { $0.y }
            .parallax(whenAvailable: ranges)
            .map { $0.map(animation.drawer(for:)) ?? DrawerEffect() }
            .subscribe(onNext: { [weak self] drawer in
                guard let self = self else { return }
                self.collectionView.isUserInteractionEnabled = drawer.isPagingEnabled
                self.collectionView.alpha = CGFloat(drawer.book.opacity)
                self.collectionView.transform = CGAffineTransform(scaleX: drawer.book.scale, y: drawer.book.scale)
                self.photoInfoHeightConstraint.constant = drawer.height
            })
            .disposed(by: disposeBag)
    }
}

extension PhotoBookViewController: UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return photos.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath)
        -> UICollectionViewCell
    {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: kPhotoBookCellID, for: indexPath)
            as! PhotoBookCollectionViewCell
        cell.image = photos[indexPath.row].image

        paging.map { $0.photo(at: indexPath.row) }
            .distinctUntilChanged()
            .subscribe(onNext: { [weak cell] appearance in
                cell?.alpha = CGFloat(appearance.opacity)
                cell?.transform = CGAffineTransform(scaleX: appearance.scale, y: appearance.scale)
            })
            .disposed(by: cell.disposeBag)
        return cell
    }
}
