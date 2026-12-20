import SwiftUI
import UIKit

// The only file with literal colours. Names follow DESIGN.md.
nonisolated private func rgb(_ hex: UInt32) -> UIColor {
    UIColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

nonisolated private func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
    Color(UIColor { $0.userInterfaceStyle == .dark ? rgb(dark) : rgb(light) })
}

extension ShapeStyle where Self == Color {
    nonisolated static var surface1: Color { dynamic(0xFFFFFF, 0x201E1C) }
    nonisolated static var surface2: Color { dynamic(0xFDF9F7, 0x171514) }
    nonisolated static var surface3: Color { dynamic(0xF9F4F2, 0x292624) }
    nonisolated static var surface4: Color { dynamic(0xEFEAE7, 0x363230) }
    nonisolated static var text1: Color { dynamic(0x1D1917, 0xF2EEEB) }
    nonisolated static var text2: Color { dynamic(0x706A67, 0xA7A19D) }
    nonisolated static var text4: Color { dynamic(0xC2BCB8, 0x5A5450) }
    nonisolated static var pomegranate: Color { Color(rgb(0xEE3423)) }
    nonisolated static var pomegranateHover: Color { Color(rgb(0xD42D1E)) }
    nonisolated static var pomegranateLight: Color { Color(rgb(0xFF6B5B)) }
    nonisolated static var pomegranateTint: Color { Color(rgb(0xFFD9D4)) }
    /// Text 1 in both modes, for text on a pomegranate tone.
    nonisolated static var ink: Color { Color(rgb(0x1D1917)) }
    /// The Clock shadow: 10% black in light mode, none in dark (the stroke is the edge).
    nonisolated static var clockShadow: Color { Color(UIColor { $0.userInterfaceStyle == .dark ? .clear : UIColor(white: 0, alpha: 0.10) }) }
    /// The 0.5pt edge of a photo or cover: Text 1 at 8% in light mode, white at 8% in dark.
    nonisolated static var photoEdge: Color { Color(UIColor { UIColor($0.userInterfaceStyle == .dark ? .white : rgb(0x1D1917)).withAlphaComponent(0.08) }) }
    /// The glyph on the + (white on pomegranate).
    nonisolated static var onPomegranate: Color { Color(rgb(0xFFFFFF)) }
}

// DESIGN.md sizes through system text styles, so they follow Dynamic Type.
extension Font {
    static var name: Font { .callout.weight(.semibold) }
    static var moment: Font { .body }
    static var momentTitle: Font { .title3.weight(.semibold) }
    static var bodyLine: Font { .callout }
    static var label: Font { .system(.subheadline, weight: .medium) }
    static var nahCaption: Font { .footnote.weight(.medium).monospacedDigit() }
    static var marker: Font { .subheadline }
}

/// Layout tokens of the feed (DESIGN.md Layout).
nonisolated enum Lane {
    static let width: CGFloat = 72
    /// The rail's centre: the 1pt rail fills x 72 to 73.
    static let rail: CGFloat = 72.5
    /// The content column starts 26pt right of the rail.
    static let content: CGFloat = rail + 26
}
