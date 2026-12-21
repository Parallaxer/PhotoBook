import SwiftUI

@main
struct IrisApp: App {
    var body: some Scene {
        WindowGroup {
            IrisBook()
                .preferredColorScheme(.dark)
                .statusBar(hidden: true)
        }
    }
}
