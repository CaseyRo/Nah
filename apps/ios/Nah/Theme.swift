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
    /// Disabled control backgrounds. No dark value in DESIGN.md: one step above Surface 4.
    nonisolated static var surface5: Color { dynamic(0xE4DFDC, 0x403B38) }
    nonisolated static var text1: Color { dynamic(0x1D1917, 0xF2EEEB) }
    nonisolated static var text2: Color { dynamic(0x706A67, 0xA7A19D) }
    /// A footnote to Text 2 (the date under a time): the lightest that keeps 4.5:1 on Surface 2.
    nonisolated static var textNote: Color { dynamic(0x77716D, 0x857F7B) }
    /// Placeholder and disabled text; in focus, a waveform that is not playing. Dark value set 2026-12-21 between Text 2 and Text 4.
    nonisolated static var text3: Color { dynamic(0xA39D99, 0x7B7571) }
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
    nonisolated static var photoEdge: Color { Color(UIColor { ($0.userInterfaceStyle == .dark ? UIColor.white : rgb(0x1D1917)).withAlphaComponent(0.08) }) }
    /// The record: Ink in light mode, a lifted #2E2926 in dark mode so it stays a disc against the ground.
    nonisolated static var recordDisc: Color { dynamic(0x1D1917, 0x2E2926) }
    /// The record's grooves: white at 10% in light mode, 12% in dark.
    nonisolated static var recordGroove: Color { Color(UIColor { UIColor(white: 1, alpha: $0.userInterfaceStyle == .dark ? 0.12 : 0.10) }) }
    /// The record's 1pt rim: Surface 4 in dark mode, none in light.
    nonisolated static var recordRim: Color { Color(UIColor { $0.userInterfaceStyle == .dark ? rgb(0x363230) : .clear }) }
    /// The reaction row's 1pt edge: Surface 4 in dark mode, none in light (the toast shadow is its edge there).
    nonisolated static var toastEdge: Color { Color(UIColor { $0.userInterfaceStyle == .dark ? rgb(0x363230) : .clear }) }
    /// Error: the Destructive button's circle.
    nonisolated static var destructive: Color { Color(rgb(0xEF4444)) }
    /// The glyph on the + (white on pomegranate).
    nonisolated static var onPomegranate: Color { Color(rgb(0xFFFFFF)) }
}

// DESIGN.md sizes through system text styles, so they follow Dynamic Type.
extension Font {
    /// A person's name at the top of their page: DESIGN.md Headline (Nunito 24/700, bundled).
    static var headline24: Font { .custom("Nunito-Bold", size: 24, relativeTo: .title2) }
    static var name: Font { .callout.weight(.semibold) }
    static var day: Font { .subheadline.weight(.semibold) }
    static var moment: Font { .body }
    static var momentTitle: Font { .title3.weight(.semibold) }
    static var bodyLine: Font { .callout }
    static var label: Font { .system(.subheadline, weight: .medium) }
    static var nahCaption: Font { .footnote.weight(.medium).monospacedDigit() }
    static var marker: Font { .subheadline }
}

/// The Ink fades over a header photo (DESIGN.md, Header photo), measured to hold 4.5:1 on a white picture.
nonisolated enum HeaderFade {
    /// Behind the words, which are Text 1's dark value.
    static let words = 0.70
    /// Behind the status bar, whose text is white there.
    static let status = 0.62
    /// From the avatar's top to the name's first line: the fade rises from nothing to `words` over it.
    static let rise: CGFloat = 96
}

/// Layout tokens of the feed (DESIGN.md Layout).
nonisolated enum Lane {
    static let width: CGFloat = 72
    /// The rail's centre: the 1pt rail fills x 72 to 73.
    static let rail: CGFloat = 72.5
    /// The clock's centre and the width its date may take, so the 44pt dial clears the faces' rings (which start at x 55.5) by 3.5pt.
    static let clockX: CGFloat = 30
    static let clockWidth: CGFloat = 50
    /// The pull clock's date: wider than the dial, as no faces are beside it in the gap, and 4pt clear of the screen's edge.
    static let pullDateWidth: CGFloat = 52
    static let pullDateScale: CGFloat = 0.6  // at xLarge, at 0.7 the month is cut off
    /// The content column starts 26pt right of the rail.
    static let content: CGFloat = rail + 26
    /// DESIGN.md, Room: a row's padding above its first line, the room to the next moment's first line, between a moment's parts and above its foot.
    static let top: CGFloat = 16
    static let between: CGFloat = 64
    static let part: CGFloat = 10
    static let foot: CGFloat = 14
}

extension Animation {
    /// DESIGN.md's two springs. Bloom may overshoot a position a little; settle never does.
    static let bloom = Animation.spring(response: 0.4, dampingFraction: 0.8)
    static let settle = Animation.spring(response: 0.25, dampingFraction: 1)
    /// Bloom's response without its overshoot, for anything that scales.
    static let bloomScale = Animation.spring(response: 0.4, dampingFraction: 1)
}
