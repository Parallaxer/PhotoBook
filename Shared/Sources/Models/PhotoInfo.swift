import UIKit

struct PhotoInfo: Identifiable {
    
    let title: String
    let detail: String
    var image: UIImage
    let id: Int
}

extension PhotoInfo {
    
    static var defaultPhotos: [PhotoInfo] {
        return [
            PhotoInfo(
                title: "Eagle owl",
                detail: "One of the largest species of owl, with distinctive orange eyes.",
                image: UIImage(named: "owl")!,
                id: 0
            ),
            PhotoInfo(
                title: "Tabby cat",
                detail: "Destroyer of worlds, drinker of milk.",
                image: UIImage(named: "cat-brown")!,
                id: 1
            ),
            PhotoInfo(
                title: "Bullfinch",
                detail: "A family oriented bird, usually seen in pairs.",
                image: UIImage(named: "bullfinch")!,
                id: 2
            ),
            PhotoInfo(
                title: "Horse",
                detail: "A majestic creature with the ability to sleep while standing.",
                image: UIImage(named: "horse")!,
                id: 3
            ),
            PhotoInfo(
                title: "Tabby cat",
                detail: "Stalker of the unsuspecting, lover of belly rubs.",
                image: UIImage(named: "cat-silver")!,
                id: 4
            ),

            PhotoInfo(
                title: "Eagle owl",
                detail: "One of the largest species of owl, with distinctive orange eyes.",
                image: UIImage(named: "owl")!,
                id: 5
            ),
            PhotoInfo(
                title: "Tabby cat",
                detail: "Destroyer of worlds, drinker of milk.",
                image: UIImage(named: "cat-brown")!,
                id: 6
            ),
            PhotoInfo(
                title: "Bullfinch",
                detail: "A family oriented bird, usually seen in pairs.",
                image: UIImage(named: "bullfinch")!,
                id: 7
            ),
            PhotoInfo(
                title: "Horse",
                detail: "A majestic creature with the ability to sleep while standing.",
                image: UIImage(named: "horse")!,
                id: 8
            ),
            PhotoInfo(
                title: "Tabby cat",
                detail: "Stalker of the unsuspecting, lover of belly rubs.",
                image: UIImage(named: "cat-silver")!,
                id: 9
            )
        ]
    }
}
