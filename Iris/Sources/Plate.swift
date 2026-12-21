import SwiftUI

/// Eye positions are fractions of the original, uncropped photograph.
struct Plate {
    let title: String
    let image: UIImage
    let eye: CGPoint
    let pigment: CGPoint
    let accent: Color
    let note: String
    let colors: ColorMap

    private init(_ index: Int, _ title: String, eye: CGPoint, pigment: CGPoint, accent: UInt32, note: String) {
        self.title = title
        image = PhotoInfo.portraits[index].image
        self.eye = eye
        self.pigment = pigment
        self.accent = Color(rgb: accent)
        self.note = note
        colors = ColorMap(image)
    }

    static let collection = [
        Plate(0, "Eagle owl", eye: .init(x: 0.521, y: 0.476), pigment: .init(x: 0.465, y: 0.522), accent: 0xFFB35B,
              note: "A crescent of orange burns under the brow. Follow it out to the fine white feathers, where the eye almost disappears into shadow."),
        Plate(1, "Amber tabby", eye: .init(x: 0.219, y: 0.213), pigment: .init(x: 0.26, y: 0.2), accent: 0xFFCE85,
              note: "A thin line splits a pool of honey. At the edge of the eye, a dark rim gives way to a fan of pale hairs."),
        Plate(2, "Bullfinch", eye: .init(x: 0.55, y: 0.265), pigment: .init(x: 0.515, y: 0.29), accent: 0xFF997D,
              note: "The smallest fleck of light separates the eye from the black cap. Below it, the feathers shift from peach to deep rust."),
        Plate(3, "Bay horse", eye: .init(x: 0.526, y: 0.324), pigment: .init(x: 0.555, y: 0.342), accent: 0xD2DA89,
              note: "A bright field frames the dark sweep of the mane. Across the forehead, a splash of white breaks the symmetry of the face."),
        Plate(4, "Silver tabby", eye: .init(x: 0.249, y: 0.308), pigment: .init(x: 0.278, y: 0.329), accent: 0x8EDCEC,
              note: "Blue gives way to green at the edge of the iris. Trace the dark outline into the silver stripes that climb toward the forehead.")
    ]
}

extension Color {
    init(rgb: UInt32) {
        self.init(.sRGB, red: Double(rgb >> 16) / 255,
                  green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255)
    }
}

/// A small sRGB copy makes sampling independent of the screen's scale and the overlays.
struct ColorMap {
    private let width = 192
    private let height: Int
    private let pixels: [UInt8]

    init(_ image: UIImage) {
        height = Int(CGFloat(width) * image.size.height / image.size.width)
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let size = CGSize(width: width, height: height)
        bytes.withUnsafeMutableBytes { buffer in
            guard let source = image.cgImage, let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let context = CGContext(data: buffer.baseAddress, width: Int(size.width), height: Int(size.height),
                                          bitsPerComponent: 8, bytesPerRow: Int(size.width) * 4,
                                          space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return }
            context.interpolationQuality = .high
            context.draw(source, in: CGRect(origin: .zero, size: size))
        }
        pixels = bytes
    }

    func sample(at point: CGPoint) -> UInt32 {
        let x = min(width - 1, max(0, Int(point.x * CGFloat(width))))
        let y = min(height - 1, max(0, Int(point.y * CGFloat(height))))
        let i = (y * width + x) * 4
        return UInt32(pixels[i]) << 16 | UInt32(pixels[i + 1]) << 8 | UInt32(pixels[i + 2])
    }
}
