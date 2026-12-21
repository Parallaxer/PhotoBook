import SwiftUI

/// The crop, moving iris and hit targets all share the same coordinate space.
struct IrisLayout {
    let size: CGSize
    let safe: EdgeInsets

    var wide: Bool { size.width > size.height }
    var compact: Bool { size.height < 730 }
    var margin: CGFloat { compact ? 20 : 26 }
    var panelWidth: CGFloat { min(wide ? size.width * 0.48 : size.width, 570) }
    var column: CGFloat { panelWidth - margin * 2 - (wide ? safe.trailing : 0) }
    var columnX: CGFloat { wide ? size.width - panelWidth + margin : (size.width - column) / 2 }
    var top: CGFloat { safe.top + (compact ? 10 : 14) }
    var bottom: CGFloat { size.height - max(safe.bottom + 10, 24) }
    var printHeight: CGFloat { min(column * 0.23, compact ? 66 : 88) }
    var notesHeight: CGFloat { compact ? 228 : 268 }
    var loupeCenter: CGPoint {
        let floor = wide ? bottom : bottom - notesHeight
        return CGPoint(x: wide ? (size.width - panelWidth + safe.leading) / 2 : size.width / 2,
                       y: (top + 44 + floor) / 2)
    }
    var loupeRadius: CGFloat {
        let available = (wide ? bottom : bottom - notesHeight) - top - 44
        return min(228, min(column * 0.405, max(54, available * 0.412)))
    }

    func frame(for plate: Plate, chrome: CGFloat = 1) -> CGRect {
        let ratio = plate.image.size.width / plate.image.size.height
        let area = CGSize(width: wide ? size.width - panelWidth * 0.7 * chrome : size.width, height: size.height)
        let h = max(area.height, area.width / ratio) * (wide ? 1 : 1.12)
        let w = h * ratio
        let target = CGPoint(x: wide ? loupeCenter.x * chrome + area.width / 2 * (1 - chrome) : area.width / 2,
                             y: area.height * (wide ? 0.48 : 0.398))
        return CGRect(x: min(0, max(area.width - w, target.x - plate.eye.x * w)),
                      y: min(0, max(area.height - h, target.y - plate.eye.y * h)),
                      width: w, height: h)
    }

    func eye(of plate: Plate, chrome: CGFloat = 1) -> CGPoint {
        let box = frame(for: plate, chrome: chrome)
        return CGPoint(x: box.minX + plate.eye.x * box.width, y: box.minY + plate.eye.y * box.height)
    }

    func sample(_ plate: Plate, offset: CGSize, zoom: CGFloat) -> CGPoint {
        let frame = frame(for: plate)
        func axis(_ focus: CGFloat, _ movement: CGFloat, _ length: CGFloat) -> CGFloat {
            let edge = min(0.5, loupeRadius / length)
            return min(1 - edge, max(edge, focus - movement))
        }
        return CGPoint(x: axis(plate.pigment.x, offset.width, frame.width * zoom),
                       y: axis(plate.pigment.y, offset.height, frame.height * zoom))
    }
}

struct OpticalPortrait: View {
    let layout: IrisLayout
    let motion: IrisMotion
    let zoom: CGFloat
    let sample: CGPoint
    let chrome: CGFloat
    private var plates: [Plate] { Plate.collection }
    private var first: Plate { plates[motion.lower] }
    private var next: Plate { plates[motion.upper] }
    private var active: Plate { plates[motion.book.visiblePhotoIndex] }

    var center: CGPoint {
        let focus = motion.alignment.value(from: layout.eye(of: first, chrome: chrome),
                                           to: layout.eye(of: next, chrome: chrome))
        return motion.lens.value(from: focus, to: layout.loupeCenter)
    }

    var radius: CGFloat {
        let base = min(layout.size.width * 0.168, layout.size.height * 0.15, 86)
        return motion.lens.value(from: base, to: layout.loupeRadius)
    }

    var body: some View {
        Canvas { context, size in
            let screen = CGRect(origin: .zero, size: size)
            let focus = center
            let amount: CGFloat = motion.reduced ? 0 : motion.pulse.value(from: 0, to: 1)
            draw(first, in: context, around: focus, scale: 1 + amount * 0.13, angle: -amount * 3)
            if motion.turn.position > 0 {
                reveal(in: context, size: size, focus: focus, amount: amount)
            }

            let ink = Color(red: 0.033, green: 0.035, blue: 0.038)
            var overlay = context
            overlay.opacity = Double(chrome)
            if layout.wide {
                overlay.fill(Path(screen), with: .linearGradient(
                    Gradient(colors: [.clear, ink]), startPoint: CGPoint(x: layout.columnX - 0.33 * layout.panelWidth, y: 0),
                    endPoint: CGPoint(x: layout.columnX + 0.05 * layout.panelWidth, y: 0)))
            }
            let gradient = Gradient(stops: [
                .init(color: .black.opacity(0.58), location: 0),
                .init(color: .clear, location: 0.24),
                .init(color: .clear, location: 0.48),
                .init(color: ink.opacity(0.68), location: 0.71),
                .init(color: ink.opacity(0.98), location: 0.93),
                .init(color: ink, location: 1)
            ])
            overlay.fill(Path(screen), with: .linearGradient(gradient, startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            let depth = CGFloat(motion.lens.position)
            if depth > 0 {
                overlay.fill(Path(screen), with: .color(ink.opacity(Double(depth) * 0.9)))
                let frame = layout.frame(for: active)
                let magnification = motion.lens.value(from: 1, to: zoom)
                let target = motion.lens.value(from: active.eye, to: sample)
                let w = frame.width * magnification
                let h = frame.height * magnification
                var loupe = overlay
                loupe.clip(to: circle(focus, radius))
                loupe.opacity = motion.reduced ? Double(depth) : 1
                loupe.draw(Image(uiImage: active.image),
                           in: CGRect(x: focus.x - w * target.x, y: focus.y - h * target.y, width: w, height: h))
            }
            overlay.opacity *= 1 - Double(amount) * 0.73
            engrave(in: overlay, center: focus, accent: active.accent)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius))
    }

    private func draw(_ plate: Plate, in context: GraphicsContext, around pivot: CGPoint,
                      scale: CGFloat, angle: CGFloat, alignEye: Bool = false) {
        var layer = context
        let source = alignEye ? layout.eye(of: plate, chrome: chrome) : pivot
        layer.translateBy(x: pivot.x, y: pivot.y)
        layer.rotate(by: .degrees(Double(angle)))
        layer.scaleBy(x: scale, y: scale)
        layer.translateBy(x: -source.x, y: -source.y)
        layer.draw(Image(uiImage: plate.image), in: layout.frame(for: plate, chrome: chrome))
    }

    private func reveal(in context: GraphicsContext, size: CGSize, focus: CGPoint, amount: CGFloat) {
        if motion.reduced {
            var fade = context
            fade.opacity = motion.turn.position
            draw(next, in: fade, around: focus, scale: 1, angle: 0)
            return
        }
        let reach = hypot(max(focus.x, size.width - focus.x), max(focus.y, size.height - focus.y)) + 2
        // Each successive disk covers the previous one. No snapshots or pre-rendered frames.
        func disk(_ progress: CGFloat, twist: CGFloat, zoom: CGFloat, opacity: Double) {
            let radius = reach * progress
            guard radius > 0 else { return }
            let aperture = circle(focus, radius)
            var glass = context
            glass.clip(to: aperture)
            glass.opacity = opacity
            // Register the new pupil with the moving aperture. Ease back to the
            // uncropped composition before the innermost disk reaches the edges.
            let magnification = 1 + amount * zoom + motion.registration.value(from: 0.5, to: 0)
            draw(next, in: glass, around: focus, scale: magnification, angle: amount * twist, alignEye: true)
            glass.stroke(aperture, with: .color(.white.opacity(Double(amount) * 0.6)), lineWidth: 2)
        }
        disk(CGFloat(motion.outer.position), twist: 12, zoom: 0.36, opacity: 0.62)
        disk(CGFloat(motion.middle.position), twist: -7, zoom: 0.22, opacity: 1)
        disk(CGFloat(motion.inner.position), twist: 0, zoom: 0.045, opacity: 1)
    }

    private func engrave(in context: GraphicsContext, center: CGPoint, accent: Color) {
        let radius = self.radius
        let depth = CGFloat(motion.lens.position)
        var dial = context
        dial.translateBy(x: center.x, y: center.y)
        if !motion.reduced {
            dial.rotate(by: .degrees(motion.alignment.position * 360 + motion.lens.position * 90))
        }
        dial.stroke(circle(.zero, radius), with: .color(.white.opacity(0.52)), lineWidth: 0.65)
        for i in 0..<96 {
            let major = i.isMultiple(of: 8)
            var line = Path()
            line.move(to: CGPoint(x: 0, y: radius + 3))
            line.addLine(to: CGPoint(x: 0, y: radius + (major ? 10 : 5.5) + depth * 3))
            dial.stroke(line, with: .color(.white.opacity(major ? 0.9 : 0.42)), lineWidth: major ? 1.15 : 0.6)
            dial.rotate(by: .degrees(3.75))
        }
        var arc = Path()
        arc.addArc(center: .zero, radius: radius, startAngle: .degrees(195),
                   endAngle: .degrees(268 + 50 * motion.lens.position), clockwise: false)
        dial.stroke(arc, with: .color(accent), lineWidth: 2)
        if depth > 0 {
            var target = Path()
            for i in 0..<4 {
                let a = CGFloat(i) * .pi / 2
                target.move(to: CGPoint(x: center.x + 5 * cos(a), y: center.y + 5 * sin(a)))
                target.addLine(to: CGPoint(x: center.x + 13 * cos(a), y: center.y + 13 * sin(a)))
            }
            let alpha = motion.caption.position
            var samples = context
            samples.translateBy(x: center.x, y: center.y)
            samples.opacity = alpha
            let frame = layout.frame(for: active)
            // Keep each mark aligned with the photograph under it, independent of dial rotation.
            for tick in 0..<96 {
                let angle = CGFloat(tick) * .pi / 48
                let source = CGPoint(x: sample.x + cos(angle) * radius * 0.9 / (frame.width * zoom),
                                     y: sample.y + sin(angle) * radius * 0.9 / (frame.height * zoom))
                let mark = CGRect(x: radius + 4, y: -2, width: tick.isMultiple(of: 8) ? 13 : 9, height: 4)
                samples.fill(Path(roundedRect: mark, cornerRadius: 1), with: .color(Color(rgb: active.colors.sample(at: source))))
                samples.rotate(by: .degrees(3.75))
            }
            context.stroke(target, with: .color(.black.opacity(alpha * 0.6)), lineWidth: 2.6)
            context.stroke(target, with: .color(.white.opacity(alpha)), lineWidth: 1.3)
        }
    }
}
