import SwiftUI

/// Overlaid above everything, in a bottom corner. Only the disc so far; the bloom comes later.
struct PlusMenu: View {
    @Binding var isOpen: Bool
    let leftHand: Bool

    var body: some View {
        ZStack {
            Color.pomegranate
            Capsule().fill(Color.onPomegranate).frame(width: 24, height: 2.5)
            Capsule().fill(Color.onPomegranate).frame(width: 2.5, height: 24)
        }
        .frame(width: 56, height: 56)
        .clipShape(.circle)
        .shadow(color: Color.pomegranate.opacity(0.15), radius: 6, y: 4)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: leftHand ? .bottomLeading : .bottomTrailing)
    }
}
