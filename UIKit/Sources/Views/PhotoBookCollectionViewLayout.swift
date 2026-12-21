import UIKit

/// Responsible for arranging items horizontally and sizing them for paging.
final class PhotoBookCollectionViewLayout: UICollectionViewFlowLayout {

    override func prepare() {
        // Make items the same size as their collection view to support paging.
        itemSize = collectionView?.bounds.size ?? CGSize.zero
        minimumInteritemSpacing = 0
        minimumLineSpacing = 0

        // Make items scroll horizontally.
        scrollDirection = .horizontal

        super.prepare()
    }
}
