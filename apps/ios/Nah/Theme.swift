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
    nonisolated static var surface2: Color { dynamic(0xFAFAFA, 0x171514) }
    nonisolated static var surface3: Color { dynamic(0xF5F5F5, 0x292624) }
    nonisolated static var surface4: Color { dynamic(0xEBEBEB, 0x363230) }
    nonisolated static var text1: Color { dynamic(0x1A1A1A, 0xF2EEEB) }
    nonisolated static var text2: Color { dynamic(0x6B6B6B, 0xA7A19D) }
    nonisolated static var text4: Color { dynamic(0xBDBDBD, 0x5A5450) }
    nonisolated static var pomegranate: Color { Color(rgb(0xEE3423)) }
    nonisolated static var pomegranateHover: Color { Color(rgb(0xD42D1E)) }
    nonisolated static var pomegranateLight: Color { Color(rgb(0xFF6B5B)) }
    nonisolated static var pomegranateTint: Color { Color(rgb(0xFFD9D4)) }
    /// Text 1 in both modes, for text on a pomegranate tone.
    nonisolated static var ink: Color { Color(rgb(0x1A1A1A)) }
    /// The Clock shadow: 10% black in light mode, none in dark (the stroke is the edge).
    nonisolated static var clockShadow: Color { Color(UIColor { $0.userInterfaceStyle == .dark ? .clear : UIColor(white: 0, alpha: 0.10) }) }
    /// The glyph on the + (white on pomegranate).
    nonisolated static var onPomegranate: Color { Color(rgb(0xFFFFFF)) }
}

// DESIGN.md sizes through system text styles, so they follow Dynamic Type.
extension Font {
    static var wordmark: Font { .custom("Nunito", fixedSize: 24).weight(.bold) }
    static var name: Font { .callout.weight(.semibold) }
    static var moment: Font { .body }
    static var momentTitle: Font { .title3.weight(.semibold) }
    static var bodyLine: Font { .callout }
    static var label: Font {
        Font(UIFontMetrics(forTextStyle: .subheadline).scaledFont(for: .systemFont(ofSize: 14, weight: .medium)))
    }
    static var nahCaption: Font { .footnote.weight(.medium).monospacedDigit() }
    static var marker: Font { .subheadline }
}

// Colours of the drawn stand-ins for photos and album artwork.
nonisolated struct StandScene {
    let sky: [Color], sea: Color, sun: Color
}

nonisolated enum Stand {
    static func day(_ seed: Int) -> StandScene {
        let k = Double(seed % 4)
        return StandScene(sky: [Color(hue: 0.58 - 0.03 * k, saturation: 0.25, brightness: 0.92),
                           Color(hue: 0.07 + 0.02 * k, saturation: 0.32, brightness: 0.98)],
                     sea: Color(hue: 0.57, saturation: 0.35, brightness: 0.58 - 0.05 * k),
                     sun: Color(hue: 0.11, saturation: 0.2, brightness: 1))
    }

    static func night(_ seed: Int) -> StandScene {
        let k = Double(seed % 4)
        return StandScene(sky: [Color(hue: 0.68 + 0.03 * k, saturation: 0.6, brightness: 0.2),
                           Color(hue: 0.95 - 0.05 * k, saturation: 0.5, brightness: 0.6)],
                     sea: Color(hue: 0.7, saturation: 0.6, brightness: 0.12),
                     sun: Color(white: 1, opacity: 0.85))
    }
}
