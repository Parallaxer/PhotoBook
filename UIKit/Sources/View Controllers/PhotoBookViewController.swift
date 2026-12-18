import Parallaxer
import RxCocoa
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

    /// Share a single scroll transform with the cells, selection and page indicator.
    private lazy var paging: Observable<PhotoBookAnimation> = {
        let count = photos.count
        guard count > 1 else { return .just(PhotoBookAnimation(page: 0, pageCount: count)) }

        let layout = collectionView.collectionViewLayout as! PhotoBookCollectionViewLayout
        let lastOffset = layout.numberOfItems.asObservable()
            .map { [weak layout] count -> CGFloat? in
                guard count > 1 else { return nil }
                return layout?.rectForItem(atIndex: count - 1)?.minX
            }
            .skipNil()
            .filter { $0 > 0 }
            .distinctUntilChanged()

        return collectionView.rx.contentOffset
            .map { $0.x }
            .parallax(over: .interval(from: .just(0), to: lastOffset))
            .map { PhotoBookAnimation(scroll: $0, pageCount: count) }
            .share(replay: 1)
    }()

    private let verticalInteractionView = UIScrollView()
    private let drawerHeight = BehaviorRelay<CGFloat>(value: 0)

    override func viewDidLoad() {
        super.viewDidLoad()
        infinitePageView.numberOfPages = photos.count
        collectionView.reloadData()
        setUpPhotoBookInteraction()
        setUpPhotoInfoInteraction()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let height = view.bounds.height
        guard height > 0, height != drawerHeight.value else { return }

        // Keep the same progress when the viewport changes size.
        let oldHeight = drawerHeight.value
        let progress = oldHeight > 0 ? verticalInteractionView.contentOffset.y / oldHeight : 0
        verticalInteractionView.frame.size.height = height
        verticalInteractionView.contentSize = CGSize(width: view.bounds.width, height: height * 2)
        drawerHeight.accept(height)
        verticalInteractionView.contentOffset.y = height * progress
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
        verticalInteractionView.rx.contentOffset
            .map { $0.y }
            .parallax(over: .interval(from: .just(0), to: drawerHeight.filter { $0 > 0 }))
            .map(animation.drawer(for:))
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
