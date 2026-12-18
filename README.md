# PhotoBook
An example app which showcases the [Parallaxer](https://github.com/Parallaxer/Parallaxer) framework.

![Parallaxer in action](/../media/Media/demo.gif?raw=true "Parallaxer in action")

## Requirements
- Swift 5.0
- iOS 15+

## Installation

Download the source, install the pods, and open the workspace in Xcode.
```
$ git clone https://github.com/Parallaxer/PhotoBook.git
$ cd PhotoBook/
$ pod install
$ open PhotoBook.xcworkspace
```

## Run the demo

Run **PhotoBook** for UIKit or **PhotoBook-SwiftUI** for SwiftUI. Swipe left or
right to turn a page, up to reveal the photo details, and down to dismiss them.

## Shared Parallaxer animations

[UIKit](UIKit/Sources/View%20Controllers/PhotoBookViewController.swift) uses RxSwift
to observe scroll offsets. [SwiftUI](SwiftUI/Sources/Animations/PhotoBookItemAnimation.swift)
uses Combine for page geometry and passes the vertical drag distance directly.
Both feed the same three animations.

| Animation | What to try |
| --- | --- |
| [PhotoBookAnimation](Shared/Sources/Animations/PhotoBookAnimation.swift) | Pause halfway between photos. One oscillation makes the scale and fade symmetric about each page center. |
| [PhotoInfoAnimation](Shared/Sources/Animations/PhotoInfoAnimation.swift) | Drag up slowly. The photo recedes immediately, while `focus(on:)` delays the drawer until the first quarter of the drag is complete. |
| [InfinitePageAnimation](Shared/Sources/Animations/InfinitePageAnimation.swift) | Swipe through all ten photos. The cursor moves to the middle, the dots wrap underneath it, then the cursor moves to the last dot. |

After `pod install`, run `Tests/Animations/run.sh` on macOS to check paging,
indicator wrapping, and drawer behavior without starting a simulator.

## License

PhotoBook is maintained by [Clifton Roberts](mailto:clifton.roberts@me.com) and released
under the MIT license. See LICENSE for details.

- Animal images are public domain, obtained via [pixabay](https://pixabay.com/) and altered
under Creative Commons CC0.
