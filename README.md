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

Choose **PhotoBook-Iris** for the interactive portrait atlas. It uses the five
original photographs once each. The two classic demos repeat them to show
the scrolling page indicator.

| In Iris | What to try |
| --- | --- |
| Turn a page | Drag sideways slowly. Three glass rings reveal the next portrait and the dial moves to its eye. Reverse the drag to unwind the transition. |
| Browse the contact sheet | Tap a thumbnail or slide across the strip to scrub through all five portraits. |
| Inspect a portrait | Swipe up, tap **+**, or choose **Field notes**. Drag inside the loupe to sample the photograph under the crosshair. The dial shows 96 colors from around the lens. |
| Change magnification | Tap **2×** to cycle through 3× and 4×. Swipe down outside the lens or tap **×** to close. |
| Hide the interface | Tap the viewfinder or the photograph. You can still swipe between portraits. Tap again to restore the controls. |

[IrisMotion](Iris/Sources/Animations/IrisMotion.swift) uses Parallaxer to turn
one page position into overlapping intervals for the three rings. A second
track moves the magnifier, retracts the strip and brings in the notes.
The Reduce Motion setting replaces the rotating page reveal with a crossfade.

Run **PhotoBook** for UIKit or **PhotoBook-SwiftUI** for SwiftUI. Swipe left or
right to turn a page, up to reveal the photo details, and down to dismiss them.

## Project layout

- [Shared](Shared) contains the photo model, asset catalogs and reusable Parallaxer animations.
- [Iris](Iris) contains the optical transitions, focal points, color sampling and SwiftUI portrait viewer.
- [UIKit](UIKit) contains the view controller, collection view layout, views, storyboards and app configuration.
- [SwiftUI](SwiftUI) contains the app entry point, views, gestures and Combine adapter.
- [Tests/Animations](Tests/Animations) checks the animation inputs and effects across the three demos.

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
