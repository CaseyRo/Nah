import ImageIO
import SwiftUI

enum CropShape: String, CaseIterable {
    case original = "Original", square = "Square", threeTwo = "3:2"

    /// Width over height; 3:2 is the feed's own shape.
    nonisolated func ratio(of image: CGSize) -> CGFloat {
        switch self { case .original: image.width / image.height; case .square: 1; case .threeTwo: 1.5 }
    }
}

/// Where the crop sits, independent of the screen: the shape, the zoom past "covers the frame" and the crop's centre as a
/// fraction of the image. All sizes are the upright image's pixels.
nonisolated struct Crop: Equatable {
    static let maxZoom: CGFloat = 5
    var shape = CropShape.original
    var zoom: CGFloat = 1
    var center = CGPoint(x: 0.5, y: 0.5)

    /// The pixels inside the frame: the largest rectangle of the shape, divided by the zoom.
    func size(in image: CGSize) -> CGSize {
        let ratio = shape.ratio(of: image)
        let width = min(image.width, image.height * ratio)
        return CGSize(width: width / zoom, height: width / ratio / zoom)
    }

    /// Back to where the photo covers the frame.
    func clamped(in image: CGSize) -> Crop {
        var c = self
        c.zoom = min(max(zoom, 1), Self.maxZoom)
        let s = c.size(in: image)
        let x = s.width / image.width / 2, y = s.height / image.height / 2
        c.center = CGPoint(x: min(max(center.x, x), 1 - x), y: min(max(center.y, y), 1 - y))
        return c
    }

    func rect(in image: CGSize) -> CGRect {
        let c = clamped(in: image), s = c.size(in: image)
        let w = min(s.width.rounded(), image.width), h = min(s.height.rounded(), image.height)
        let x = min(max((c.center.x * image.width - w / 2).rounded(), 0), image.width - w)
        let y = min(max((c.center.y * image.height - h / 2).rounded(), 0), image.height - h)
        return CGRect(x: x, y: y, width: w, height: h)
    }

    /// The finger moved the photo by `delta` points in a frame `frame` points wide. Past an edge it follows at a third.
    mutating func drag(_ delta: CGSize, frame: CGFloat, image: CGSize) {
        let scale = frame / size(in: image).width, limit = clamped(in: image).center
        center.x -= delta.width / scale / image.width / (center.x == limit.x ? 1 : 3)
        center.y -= delta.height / scale / image.height / (center.y == limit.y ? 1 : 3)
    }

    /// Zoom by `factor` keeping the pixel under `point` (from the frame's centre) where it is.
    mutating func pinch(_ factor: CGFloat, at point: CGPoint, frame: CGFloat, image: CGSize) {
        let before = frame / size(in: image).width
        let past = zoom * factor < 1 || zoom * factor > Self.maxZoom
        zoom *= past ? pow(factor, 1 / 3) : factor
        let after = frame / size(in: image).width
        center.x += point.x * (1 / before - 1 / after) / image.width
        center.y += point.y * (1 / before - 1 / after) / image.height
    }
}

extension UIImage {
    /// The upright image's size in pixels.
    nonisolated var pixels: CGSize { CGSize(width: size.width * scale, height: size.height * scale) }

    /// A picked photo, upright, decoded straight to at most 3000px on its long side: a 48 megapixel original is never held whole.
    @concurrent nonisolated static func picked(_ data: Data) async -> UIImage? {
        CGImageSourceCreateWithData(data as CFData, nil).flatMap { decoded($0, atMost: 3000) }
    }

    nonisolated private static func decoded(_ source: CGImageSource, atMost long: Int) -> UIImage? {
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: long] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options).map { UIImage(cgImage: $0) }
    }

    /// `crop` of this photo, cut from the picked file when there is one, so a deep crop keeps the original's pixels up to 3000px.
    @concurrent nonisolated func cut(_ crop: Crop, from original: Data?) async -> UIImage {
        if let original, let source = CGImageSourceCreateWithData(original as CFData, nil),
           let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
           let width = info[kCGImagePropertyPixelWidth] as? Int, let height = info[kCGImagePropertyPixelHeight] as? Int {
            // Decoded only as large as makes the crop 3000px long, and let go when this returns.
            let part = crop.clamped(in: pixels).size(in: pixels)
            let share = max(part.width, part.height) / max(pixels.width, pixels.height)
            if let full = Self.decoded(source, atMost: min(max(width, height), Int(3000 / share))) {
                return await full.cropped(to: crop.rect(in: full.pixels))
            }
        }
        return await cropped(to: crop.rect(in: pixels))
    }

    /// `rect` of the upright image, pixel for pixel; drawing applies the EXIF orientation.
    @concurrent nonisolated func cropped(to rect: CGRect) async -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard  // a wide-colour photo would otherwise take twice the memory
        return UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
            draw(in: CGRect(origin: CGPoint(x: -rect.minX, y: -rect.minY), size: pixels))
        }
    }
}

/// The full-screen cropper: the photo moves under a fixed frame. Nothing is applied until Done.
struct Cropper: View {
    let photo: UIImage
    let onDone: (Crop) -> Void
    let onCancel: () -> Void

    @State private var crop: Crop
    @State private var dragged = CGSize.zero
    @State private var magnified: CGFloat = 1
    @GestureState private var dragging = false
    @GestureState private var pinching = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(photo: UIImage, crop: Crop, onDone: @escaping (Crop) -> Void, onCancel: @escaping () -> Void) {
        (self.photo, self.onDone, self.onCancel) = (photo, onDone, onCancel)
        _crop = State(initialValue: crop)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                bar("Cancel", id: "crop.cancel", action: onCancel)
                Spacer()
                bar("Done", id: "crop.done") { onDone(crop.clamped(in: photo.pixels)) }
            }
            .padding(.horizontal, 20).padding(.vertical, 4)
            GeometryReader { area in stage(area.size) }.clipped()
            FlowLayout(spacing: 8) {
                ForEach(CropShape.allCases, id: \.self) { chip($0) }
            }
            .padding(.horizontal, 20).padding(.vertical, 8)
        }
        .background(Color.surface2.ignoresSafeArea())
        .accessibilityAction(.escape, onCancel)
    }

    private func bar(_ word: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(word).font(.label).foregroundStyle(.text1).frame(minWidth: 44, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(PressStyle()).dynamicTypeSize(...DynamicTypeSize.accessibility2).accessibilityIdentifier(id)
    }

    private func stage(_ area: CGSize) -> some View {
        let image = photo.pixels, ratio = crop.shape.ratio(of: image)
        let width = max(1, min(area.width - 32, (area.height - 32) * ratio))
        let frame = CGSize(width: width, height: width / ratio)
        let scale = width / crop.size(in: image).width
        let middle = CGPoint(x: area.width / 2, y: area.height / 2)
        let grid = dragging || pinching
        return ZStack {
            Image(uiImage: photo).resizable()
                .frame(width: image.width * scale, height: image.height * scale)
                .offset(x: (0.5 - crop.center.x) * image.width * scale, y: (0.5 - crop.center.y) * image.height * scale)
                .frame(width: area.width, height: area.height)
            Path { p in
                p.addRect(CGRect(origin: .zero, size: area))
                p.addRect(CGRect(x: middle.x - frame.width / 2, y: middle.y - frame.height / 2, width: frame.width, height: frame.height))
            }
            .fill(Color.ink.opacity(0.6), style: FillStyle(eoFill: true))
            Path { p in
                for third in [1.0 / 3, 2.0 / 3] {
                    p.move(to: CGPoint(x: frame.width * third, y: 0)); p.addLine(to: CGPoint(x: frame.width * third, y: frame.height))
                    p.move(to: CGPoint(x: 0, y: frame.height * third)); p.addLine(to: CGPoint(x: frame.width, y: frame.height * third))
                }
            }
            .stroke(Color.onPomegranate.opacity(0.7), lineWidth: 0.5)
            .frame(width: frame.width, height: frame.height)
            .opacity(grid ? 1 : 0)
            Rectangle().strokeBorder(Color.onPomegranate, lineWidth: 1).frame(width: frame.width, height: frame.height)
        }
        .frame(width: area.width, height: area.height)
        .contentShape(.rect)
        .onTapGesture(count: 2) { move { $0.zoom = 1; $0.center = CGPoint(x: 0.5, y: 0.5) } }
        .gesture(DragGesture()
            .updating($dragging) { _, on, _ in on = true }
            .onChanged {
                crop.drag(CGSize(width: $0.translation.width - dragged.width, height: $0.translation.height - dragged.height), frame: width, image: image)
                dragged = $0.translation
            })
        .simultaneousGesture(MagnifyGesture()
            .updating($pinching) { _, on, _ in on = true }
            .onChanged {
                let point = CGPoint(x: $0.startLocation.x - middle.x, y: $0.startLocation.y - middle.y)
                crop.pinch($0.magnification / magnified, at: point, frame: width, image: image)
                magnified = $0.magnification
            })
        // The gesture states also fall when the system takes a gesture away, so the photo never stays pulled off the frame.
        .onChange(of: dragging) { if !dragging { dragged = .zero; move { _ in } } }
        .onChange(of: pinching) { if !pinching { magnified = 1; move { _ in } } }
        .accessibilityElement()
        .accessibilityLabel("Photo").accessibilityValue("Zoom \(Int((crop.zoom * 100).rounded())) percent")
        .accessibilityAdjustableAction { direction in
            move { $0.zoom *= direction == .increment ? 1.25 : 0.8 }
        }
        .accessibilityIdentifier("crop.photo")
    }

    /// Changes the crop and springs it back over the frame; under Reduce Motion it is simply there.
    private func move(_ change: (inout Crop) -> Void) {
        var next = crop
        change(&next)
        withAnimation(reduceMotion ? nil : .settle) { crop = next.clamped(in: photo.pixels) }
    }

    /// A shape chip (DESIGN.md Chips).
    private func chip(_ shape: CropShape) -> some View {
        let on = crop.shape == shape
        return Button { move { $0.shape = shape } } label: {
            Text(shape.rawValue).font(.label).foregroundStyle(on ? Color.ink : .text1)
                .padding(.horizontal, 14).frame(minWidth: 44, minHeight: 36)
                .background(on ? Color.pomegranateTint : .surface1, in: .capsule)
                .overlay { Capsule().strokeBorder(Color.surface4, lineWidth: 1) }
                .frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(PressStyle()).accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("crop.shape.\(shape.rawValue)")
    }
}
