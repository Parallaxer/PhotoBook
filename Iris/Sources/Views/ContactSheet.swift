import SwiftUI

struct ContactSheet: View {
    let motion: IrisMotion
    let layout: IrisLayout
    let select: (Int) -> Void
    let scrub: (CGFloat, Bool) -> Void

    private let plates = Plate.collection
    private let gap: CGFloat = 7

    var body: some View {
        let width = layout.column
        let growth = motion.reduced ? 0 : width * 0.096
        let base = (width - growth - gap * CGFloat(plates.count - 1)) / CGFloat(plates.count)
        let selected = motion.book.visiblePhotoIndex

        VStack(spacing: 9) {
            Canvas { context, size in
                let count = (plates.count - 1) * 12
                let end = CGFloat(plates.count - 1)
                let cursor = motion.book.pages?.progress.value(from: 0, to: end) ?? 0
                for tick in 0...count {
                    let index = CGFloat(tick) / 12
                    let distance = abs(index - cursor)
                    let h: CGFloat = tick.isMultiple(of: 12) ? 9 : (tick.isMultiple(of: 3) ? 5 : 3)
                    let x = 1 + (size.width - 2) * CGFloat(tick) / CGFloat(count)
                    let rect = CGRect(x: x, y: (size.height - h) * 0.5, width: 0.8, height: h)
                    context.fill(Path(rect), with: .color(.white.opacity(distance < 0.08 ? 0 : 0.38)))
                }
                let x = 1 + (size.width - 2) * cursor / end
                context.fill(Path(roundedRect: CGRect(x: x - 1.5, y: 0, width: 3, height: size.height), cornerRadius: 1.5),
                             with: .color(plates[selected].accent))
            }
            .frame(height: 14)
            HStack(spacing: gap) {
                ForEach(plates.indices, id: \.self) { i in
                    let emphasis = motion.emphasis(i)
                    let plate = plates[i]
                    Button { select(i) } label: {
                        Image(uiImage: plate.image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: base + growth * CGFloat(emphasis.position), height: layout.printHeight)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .opacity(emphasis.value(from: 0.61, to: 1))
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .strokeBorder(plate.accent.opacity(emphasis.position), lineWidth: 2))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Plate \(i + 1), \(plate.title)")
                    .accessibilityAddTraits(i == selected ? .isSelected : [])
                }
            }
        }
        .frame(width: width)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 5)
            .onChanged { value in scrub(value.location.x / width, false) }
            .onEnded { value in scrub(value.location.x / width, true) })
    }
}

/// A six-bladed aperture drawn at the size of the wordmark.
struct ApertureMark: View {
    var body: some View {
        Canvas { context, size in
            let radius = size.width / 2
            context.translateBy(x: radius, y: radius)
            context.scaleBy(x: radius, y: radius)
            for _ in 0..<6 {
                var blade = Path()
                blade.move(to: CGPoint(x: -0.135, y: -0.398))
                blade.addArc(center: .zero, radius: 1, startAngle: .degrees(-77),
                             endAngle: .degrees(-24), clockwise: false)
                blade.closeSubpath()
                context.fill(blade, with: .foreground)
                context.rotate(by: .degrees(60))
            }
        }
        .frame(width: 27, height: 27)
        .accessibilityHidden(true)
    }
}
