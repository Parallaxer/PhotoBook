import SwiftUI

struct ContentView: View {
    private let photos = PhotoInfo.defaultPhotos
    @State private var selection = 0
    @State private var position: CGFloat = 0
    @State private var showingInfo = false
    @GestureState private var drag: CGFloat?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black
                if !photos.isEmpty {
                    book(bottomInset: geometry.safeAreaInsets.bottom)
                }
            }
            .ignoresSafeArea()
        }
        .statusBar(hidden: true)
    }

    private func book(bottomInset: CGFloat) -> some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            let offset = drawerOffset(height: height)

            TabView(selection: $selection) {
                ForEach(photos.indices, id: \.self) { index in
                    PhotoBookItem(photo: photos[index]) { distance in
                        // Only the page nearest the center drives the indicator and details.
                        if abs(distance) <= 0.5 {
                            position = CGFloat(index) - distance
                        }
                    }
                    .ignoresSafeArea()
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .coordinateSpace(name: "PhotoBook")
            .onChange(of: selection) { position = CGFloat($0) }
            .modifier(DrawerTransition(
                photos: photos, position: position, bottomInset: bottomInset, height: height, offset: offset))
            .contentShape(Rectangle())
            .simultaneousGesture(drawerGesture(height: height))
            .animation(.easeOut(duration: 0.3), value: drag == nil)
        }
    }

    // UIScrollView supplies resistance outside its bounds. Give the SwiftUI drag the same behavior.
    private func drawerOffset(height: CGFloat) -> CGFloat {
        let offset = (showingInfo ? height : 0) - (drag ?? 0)
        let edge = min(max(offset, 0), height)
        let overscroll = offset - edge
        guard height > 0, overscroll != 0 else { return edge }
        return edge + overscroll * 0.55 / (1 + 0.55 * abs(overscroll) / height)
    }

    private func drawerGesture(height: CGFloat) -> some Gesture {
        DragGesture()
            .updating($drag) { value, state, _ in
                let translation = value.translation
                if abs(translation.height) > abs(translation.width) {
                    state = translation.height
                }
            }
            .onEnded { value in
                let distance = value.translation.height
                guard abs(distance) > abs(value.translation.width) else { return }

                // Flicks follow their direction of travel. A slow drag settles at the nearer end.
                let momentum = value.predictedEndTranslation.height - distance
                if abs(momentum) > 100 {
                    showingInfo = momentum < 0
                } else {
                    showingInfo = (showingInfo ? height : 0) - distance > height / 2
                }
            }
    }
}

private struct PhotoBookItem: View {
    let photo: PhotoInfo
    let onScroll: (CGFloat) -> Void
    @StateObject private var animation = PhotoBookItemAnimation()

    var body: some View {
        GeometryReader { geometry in
            let distance = geometry.frame(in: .named("PhotoBook")).minX / max(geometry.size.width, 1)
            Image(uiImage: photo.image)
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .opacity(animation.appearance.opacity)
                .scaleEffect(animation.appearance.scale)
                .accessibilityLabel(photo.title)
                .onAppear { animation.update(distanceInPages: distance) }
                .onChange(of: distance) { distance in
                    animation.update(distanceInPages: distance)
                    onScroll(distance)
                }
        }
    }
}

/// Keep the Parallaxer transforms running as the drawer settles after release.
private struct DrawerTransition: AnimatableModifier {
    let photos: [PhotoInfo]
    let position: CGFloat
    let bottomInset: CGFloat
    let height: CGFloat
    var offset: CGFloat

    var animatableData: CGFloat {
        get { offset }
        set { offset = newValue }
    }

    func body(content: Content) -> some View {
        let book = PhotoBookAnimation(page: position, pageCount: photos.count)
        let drawer = PhotoInfoAnimation().drawer(offset: offset, height: height)
        ZStack(alignment: .bottom) {
            content
                .scaleEffect(drawer.book.scale)
                .opacity(drawer.book.opacity)
                .allowsHitTesting(drawer.isPagingEnabled)

            InfinitePageView(book: book, pageCount: photos.count)
                .padding(.bottom, bottomInset + 20)
                .allowsHitTesting(false)

            if drawer.height > 0 {
                PhotoInfoView(photo: photos[book.visiblePhotoIndex])
                    .frame(height: drawer.height, alignment: .top)
                    .background(Color(red: 0.1735, green: 0.0666, blue: 0.315))
                    .clipped()
                    .opacity(0.5)
                    .transition(.identity)
            }
        }
    }
}

private struct PhotoInfoView: View {
    let photo: PhotoInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(photo.title)
                .font(.custom("Helvetica", fixedSize: 24))
            Text(photo.detail)
                .font(.custom("Helvetica", fixedSize: 18))
        }
        .foregroundColor(.white)
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
