import SwiftUI

// shortcut: fixed 24-hour time, follow the locale once the lane is designed for AM/PM
func clock24(_ date: Date) -> String {
    let c = Calendar.current.dateComponents([.hour, .minute], from: date)
    return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
}

/// A text cut at six lines, with "Read on" only when the text really is cut.
private struct MomentText: View {
    let text: String
    @State private var shown: CGFloat = 0
    @State private var full: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.moment).lineSpacing(3).lineLimit(6)
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { shown = $0 })
                .background(alignment: .top) {
                    Text(text).font(.moment).lineSpacing(3).fixedSize(horizontal: false, vertical: true).hidden()
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { full = $0 })
                }
            if full > shown + 1 {
                Text("Read on").font(.label).foregroundStyle(.text2)
            }
        }
    }
}

struct MomentRow: View {
    let moment: Moment
    let isMine: Bool
    /// Reduce Motion: this is the lane label nearest the feed's middle.
    var emphasis = false
    @Binding var labelY: CGFloat

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(clock24(moment.at))
                .font(.nahCaption).foregroundStyle(.text2)
                .lineLimit(1).minimumScaleFactor(0.6)
                .opacity(emphasis ? 0 : 1)
                .frame(width: 52, alignment: .trailing)
                .overlay(alignment: .topTrailing) {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(clock24(moment.at)).font(.footnote.weight(.semibold).monospacedDigit()).foregroundStyle(.text1)
                        Text(clockDate(moment.at)).font(.caption.weight(.medium)).foregroundStyle(.text2).multilineTextAlignment(.trailing)
                    }
                    .fixedSize(horizontal: false, vertical: true).opacity(emphasis ? 1 : 0)
                }
                .animation(.easeInOut(duration: 0.15), value: emphasis)
                .padding(.trailing, 12)
                .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .named(feedSpace)).midY }, action: { labelY = $0 })
            content.padding(.leading, 17)  // 1pt rail + 16pt
        }
        .padding(.top, 16).padding(.bottom, 20)
        .overlay(alignment: .leading) { Rectangle().fill(.surface4).frame(width: 1).padding(.leading, 64) }
    }

    @ViewBuilder private var content: some View {
        if case .deleted = moment.body {
            Text("\(moment.by.name) deleted this moment.").font(.marker).foregroundStyle(.text2)
                .padding(.trailing, 16).frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text(moment.by.name).font(.name).foregroundStyle(.text1)
                momentBody
                foot
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var momentBody: some View {
        switch moment.body {
        case .text(let title, let text):
            if let title {
                Text(title).font(.momentTitle).foregroundStyle(.text1).padding(.trailing, 16)
            }
            MomentText(text: text).foregroundStyle(.text1).padding(.trailing, 16)
        case .photo(let seed, let line):
            Placeholder(seed: seed, night: false)
                .aspectRatio(310.0 / 206.0, contentMode: .fit)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 8, bottomLeadingRadius: 8))
            caption(line)
        case .voice(let seconds, let line):
            HStack(spacing: 12) {
                Image(systemName: "play.fill").font(.system(size: 14)).foregroundStyle(.text1)
                    .frame(width: 40, height: 40).background(.surface3, in: .circle)
                Waveform(seed: moment.id)
                Text("\(seconds / 60):\(String(format: "%02d", seconds % 60))").font(.nahCaption).foregroundStyle(.text2)
            }
            .padding(.trailing, 16)
            caption(line)
        case .music(let title, let artist, let seed):
            HStack(spacing: 12) {
                Placeholder(seed: seed, night: true).frame(width: 64, height: 64).clipShape(.rect(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.name).foregroundStyle(.text1)
                    Text(artist).font(.label).foregroundStyle(.text2)
                }
            }
            .padding(.trailing, 16)
        case .deleted:
            EmptyView()
        }
    }

    @ViewBuilder private func caption(_ line: String?) -> some View {
        if let line {
            Text(line).font(.bodyLine).lineSpacing(1).foregroundStyle(.text1).padding(.trailing, 16)
        }
    }

    @ViewBuilder private var foot: some View {
        if isMine {
            if !moment.reactions.isEmpty {
                FlowLayout(spacing: 16) {
                    ForEach(moment.reactions.indices, id: \.self) { i in
                        let (person, reaction) = moment.reactions[i]
                        HStack(spacing: 6) {
                            Avatar(person: person, size: 24)
                            ReactionFace(reaction: reaction)
                            Text(person.name).font(.nahCaption).foregroundStyle(.text2)
                        }
                    }
                }
                .padding(.trailing, 88)  // ends before the + column: 56pt disc and 24pt margin, with room
            }
        } else {
            HStack(spacing: 12) {
                ReactionButton()
                if let place = moment.place { Text(place).font(.nahCaption).foregroundStyle(.text2) }
            }
            .padding(.trailing, 16)
        }
    }
}
