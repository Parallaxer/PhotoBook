import SwiftUI

struct IrisBook: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var page: CGFloat = 0
    @State private var depth: CGFloat = 0
    @State private var zoom: CGFloat = 2
    @State private var pan = CGSize.zero
    @State private var immersive = false
    @State private var drag: Drag?
    private let plates = Plate.collection
    private let detent = UISelectionFeedbackGenerator()

    private enum Drag {
        case turn(CGFloat), inspect(CGFloat), sample(CGSize)
    }

    var body: some View {
        GeometryReader { safe in
            GeometryReader { proxy in
                let layout = IrisLayout(size: proxy.size, safe: safe.safeAreaInsets)
                IrisStage(layout: layout, reduced: reduced, page: page, depth: depth, zoom: zoom,
                          chrome: immersive ? 0 : 1, pan: pan, select: select, scrub: scrub,
                          inspect: inspect, changeZoom: changeZoom, toggle: toggle)
                    .simultaneousGesture(navigate(layout))
                    .onChange(of: Int(page.rounded())) { _ in detent.selectionChanged() }
                    .onChange(of: zoom) { _ in
                        if depth == 1 { detent.selectionChanged() }
                    }
                    .accessibilityAction(.escape) {
                        if immersive { toggle() } else { inspect(false) }
                    }
            }
            .ignoresSafeArea()
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func select(_ index: Int) {
        let next = CGFloat(min(plates.count - 1, max(0, index)))
        let duration = reduced ? 0.2 : 0.38 + 0.11 * Double(abs(next - page))
        withAnimation(.easeInOut(duration: duration)) {
            page = next
            depth = 0
        }
    }

    private func scrub(_ fraction: CGFloat, _ finished: Bool) {
        let position = min(1, max(0, fraction)) * CGFloat(plates.count - 1)
        if finished {
            select(Int(position.rounded()))
        } else {
            page = position
        }
    }

    private func inspect(_ show: Bool) {
        if show {
            zoom = 2
            pan = .zero
        }
        withAnimation(.easeInOut(duration: reduced ? 0.16 : 0.52)) {
            depth = show ? 1 : 0
        }
    }

    private func changeZoom() {
        withAnimation(.easeInOut(duration: reduced ? 0.1 : 0.34)) {
            zoom = zoom >= 4 ? 2 : zoom + 1
        }
    }

    private func toggle() {
        withAnimation(.easeInOut(duration: 0.3)) { immersive.toggle() }
    }

    private func navigate(_ layout: IrisLayout) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                let x = value.translation.width
                let y = value.translation.height
                let start = value.startLocation
                if drag == nil {
                    let stripTop = layout.bottom - layout.printHeight - 28
                    if !immersive && depth == 0 && start.y >= stripTop &&
                        start.x >= layout.columnX && start.x <= layout.columnX + layout.column { return }
                    let center = layout.loupeCenter
                    if depth == 1 && hypot(start.x - center.x, start.y - center.y) < layout.loupeRadius {
                        drag = .sample(pan)
                    } else if abs(x) > abs(y) && depth == 0 {
                        drag = .turn(page)
                    } else if !immersive {
                        drag = .inspect(depth)
                    }
                }
                switch drag {
                case .turn(let origin):
                    let delta = min(1, max(-1, x / min(510, layout.size.width)))
                    page = min(CGFloat(plates.count - 1), max(0, origin - delta))
                case .inspect(let origin):
                    depth = min(1, max(0, origin - y / (layout.size.height * 0.48)))
                case .sample(let origin):
                    let plate = plates[Int(page.rounded())]
                    let frame = layout.frame(for: plate)
                    let delta = CGSize(width: origin.width + x / (frame.width * zoom),
                                       height: origin.height + y / (frame.height * zoom))
                    let point = layout.sample(plate, offset: delta, zoom: zoom)
                    pan = CGSize(width: plate.pigment.x - point.x, height: plate.pigment.y - point.y)
                case nil: break
                }
            }
            .onEnded { value in
                defer { drag = nil }
                switch drag {
                case .turn(let origin):
                    let predicted = value.predictedEndTranslation.width / min(510, layout.size.width)
                    select(Int((origin - min(1, max(-1, predicted))).rounded()))
                case .inspect(let origin):
                    let projected = value.predictedEndTranslation.height / (layout.size.height * 0.48)
                    let open = origin - projected >= 0.5
                    if open && origin == 1 {
                        withAnimation(.easeOut(duration: 0.25)) { depth = 1 }
                    } else {
                        inspect(open)
                    }
                case .sample, nil: break
                }
            }
    }
}

/// Interpolate the inputs, then ask Parallaxer for each frame. Buttons, swipes
/// and scrubbing therefore pass through the same intermediate compositions.
private struct IrisStage: View, Animatable {
    let layout: IrisLayout
    let reduced: Bool
    var page: CGFloat
    var depth: CGFloat
    var zoom: CGFloat
    var chrome: CGFloat
    let pan: CGSize
    let select: (Int) -> Void
    let scrub: (CGFloat, Bool) -> Void
    let inspect: (Bool) -> Void
    let changeZoom: () -> Void
    let toggle: () -> Void

    typealias Pair = AnimatablePair<CGFloat, CGFloat>
    var animatableData: AnimatablePair<Pair, Pair> {
        get { .init(.init(page, depth), .init(zoom, chrome)) }
        set {
            (page, depth) = (newValue.first.first, newValue.first.second)
            (zoom, chrome) = (newValue.second.first, newValue.second.second)
        }
    }

    private let plates = Plate.collection
    private var motion: IrisMotion { IrisMotion(page: page, count: plates.count, depth: depth, reduced: reduced) }

    var body: some View {
        let motion = self.motion
        let index = motion.book.visiblePhotoIndex
        let plate = plates[index]
        let point = layout.sample(plate, offset: pan, zoom: zoom)
        let photo = OpticalPortrait(layout: layout, motion: motion, zoom: zoom, sample: point, chrome: chrome)
        let center = photo.center
        let shift = photo.radius * 0.7071
        ZStack(alignment: .topLeading) {
            Color(red: 0.033, green: 0.035, blue: 0.038)
                .contentShape(Rectangle())
                .onTapGesture { if depth == 0 { toggle() } }
                .accessibilityLabel(plate.title)
                .accessibilityHint("Swipe to turn pages. Double tap to toggle the controls.")
                .accessibilityAdjustableAction { direction in
                    guard depth == 0 else { return }
                    select(index + (direction == .increment ? 1 : -1))
                }
            photo
            Group {
                header(plate)
                Button {
                    if depth > 0.5 { changeZoom() } else { inspect(true) }
                } label: {
                    ZStack {
                        Circle().fill(plate.accent)
                            .frame(width: 31 + 13 * depth, height: 31 + 13 * depth)
                        if depth > 0.5 {
                            Text("\(Int(zoom.rounded()))×").font(.system(size: 16, weight: .semibold, design: .rounded))
                        } else {
                            Image(systemName: "plus").font(.system(size: 14, weight: .semibold))
                        }
                    }
                    .foregroundColor(.black)
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
                    .shadow(color: .black.opacity(0.38), radius: 8, y: 2)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(depth > 0.5 ? "Change magnification" : "Inspect eye")
                .accessibilityValue(depth > 0.5 ? "\(Int(zoom.rounded())) times" : "")
                .opacity(1 - motion.pulse.position)
                .position(x: center.x + shift, y: center.y + shift)

                if depth < 1 {
                    cover(plate, index, motion)
                    ContactSheet(motion: motion, layout: layout, select: select, scrub: scrub)
                        .offset(x: layout.columnX, y: layout.bottom - layout.printHeight - 23
                                + (reduced ? 0 : motion.strip.value(from: 0, to: 70)))
                        .opacity(1 - motion.strip.position)
                        .allowsHitTesting(depth == 0)
                }
                if depth > 0 {
                    notes(plate, index, sample: point)
                        .offset(x: layout.columnX, y: layout.bottom - layout.notesHeight
                                + (reduced ? 0 : motion.caption.value(from: 48, to: 0)))
                        .opacity(motion.caption.position)
                }
            }
            .opacity(Double(chrome))
            .allowsHitTesting(chrome > 0.5)
            .accessibilityHidden(chrome < 0.5)
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .clipped()
        .foregroundColor(Color(white: 0.98))
        .transaction { $0.animation = nil }
    }

    private func header(_ plate: Plate) -> some View {
        HStack(spacing: 10) {
            ApertureMark()
                .foregroundColor(plate.accent)
                .rotationEffect(.degrees(reduced ? 0 : -page * 120 - depth * 60))
            Text("IRIS")
                .font(.system(size: 17, weight: .bold))
                .tracking(4)
            Spacer()
            Button {
                if depth > 0.5 { inspect(false) } else { toggle() }
            } label: {
                Image(systemName: depth > 0.5 ? "xmark" : "viewfinder")
                    .font(.system(size: 18, weight: .medium))
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.black.opacity(0.32)))
                    .overlay(Circle().strokeBorder(.white.opacity(0.28), lineWidth: 0.75))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(depth > 0.5 ? "Close notes" : "Hide controls")
        }
        .padding(.leading, layout.safe.leading + layout.margin)
        .padding(.trailing, layout.safe.trailing + layout.margin)
        .padding(.top, layout.top)
        .shadow(color: .black.opacity(0.38), radius: 5, y: 1)
    }

    private func marker(_ plate: Plate, _ index: Int) -> some View {
        HStack(spacing: 9) {
            Text(String(format: "PLATE  %02d", index + 1)).tracking(1).foregroundColor(plate.accent)
            Rectangle().fill(.white.opacity(0.47)).frame(width: 26, height: 1)
            Text(String(format: "%02d", plates.count)).foregroundColor(.white.opacity(0.8))
        }
        .font(.system(size: 12, weight: .semibold, design: .monospaced))
    }

    private func cover(_ plate: Plate, _ index: Int, _ motion: IrisMotion) -> some View {
        let height = layout.compact ? CGFloat(108) : 132
        let turn = CGFloat(motion.turn.position)
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                marker(plate, index)
                Spacer()
                Button { inspect(true) } label: {
                    HStack(spacing: 6) {
                        Text("Field notes").font(.system(size: 14, weight: .medium))
                        Image(systemName: "arrow.up").font(.system(size: 12, weight: .semibold))
                    }
                    .frame(height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            ZStack(alignment: .leading) {
                ForEach(plates.indices, id: \.self) { i in
                    if i == motion.lower || i == motion.upper {
                        Text(plates[i].title)
                            .font(.system(size: min(layout.compact ? 52 : 70, layout.column * 0.185), design: .serif))
                            .tracking(-2.1)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .offset(y: reduced ? 0 : (CGFloat(i - motion.lower) - turn) * 64)
                            .opacity(motion.titleOpacity(i))
                            .accessibilityHidden(i != index)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
        }
        .frame(width: layout.column, height: height, alignment: .topLeading)
        .shadow(color: .black.opacity(0.32), radius: 10, y: 3)
        .opacity(1 - motion.strip.position)
        .offset(x: layout.columnX, y: layout.bottom - layout.printHeight - 33 - height)
    }

    private func notes(_ plate: Plate, _ index: Int, sample: CGPoint) -> some View {
        let rgb = plate.colors.sample(at: sample)
        return VStack(alignment: .leading, spacing: layout.compact ? 8 : 11) {
            marker(plate, index)
            Text(plate.title)
                .font(.system(size: layout.compact ? 36 : 44, design: .serif))
                .tracking(-1)
                .lineLimit(1).minimumScaleFactor(0.68)
            Text(plate.note)
                .font(.system(size: layout.compact ? 15 : 17))
                .foregroundColor(.white.opacity(0.83))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Divider().background(.white.opacity(0.24))
            HStack(spacing: 9) {
                Circle().fill(Color(rgb: rgb)).frame(width: 24, height: 24)
                    .overlay(Circle().strokeBorder(.white.opacity(0.5)))
                Text(String(format: "#%06X", rgb))
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                Spacer()
                Image(systemName: "hand.draw")
                Text("Drag to sample").font(.system(size: 14))
            }
            .frame(height: 40)
        }
        .frame(width: layout.column, height: layout.notesHeight, alignment: .topLeading)
    }
}
