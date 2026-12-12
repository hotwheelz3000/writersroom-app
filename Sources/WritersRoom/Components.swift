import SwiftUI

/// Writing tip on a soft blue note.
struct TipNote: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "lightbulb.fill")
                .font(.footnote)
                .foregroundStyle(Theme.blue)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.tipText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tip.opacity(0.7), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: 12, bottomLeadingRadius: 12, style: .continuous)
                .fill(Theme.blue.opacity(0.8))
                .frame(width: 3)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tip: \(text)")
    }
}

/// A labelled text field that grows with its text.
struct CardField: View {
    let label: String
    @Binding var text: String
    var prompt: String = ""
    var multiline = false
    var script = false
    var serifTitle = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label)
                .font(Theme.label)
                .foregroundStyle(focused ? Theme.blue : Theme.muted)
            TextField(prompt, text: $text, axis: multiline ? .vertical : .horizontal)
                .font(serifTitle ? Theme.title : (script ? Theme.script : .body))
                .foregroundStyle(Theme.ink)
                .lineLimit(multiline ? 2...10 : 1...1)
                .focused($focused)
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .background(Theme.well, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(focused ? Theme.blue.opacity(0.7) : Color.white.opacity(0.05), lineWidth: 1)
                )
                .animation(.easeOut(duration: 0.15), value: focused)
                .accessibilityLabel(label)
        }
    }
}

/// A coloured name chip for a character.
struct CharacterChip: View {
    let name: String
    let color: Color
    var selected = true

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(name).lineLimit(1)
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(selected ? color.opacity(0.16) : Color.clear, in: Capsule())
        .overlay(Capsule().strokeBorder(selected ? color.opacity(0.4) : Theme.rule, lineWidth: 1))
        .foregroundStyle(selected ? Theme.ink : Theme.muted)
    }
}

/// Wrapping row layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0 && x + s.width > width {
                y += row + spacing
                x = 0
                row = 0
            }
            x += s.width + spacing
            row = max(row, s.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: min(widest, width), height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > bounds.minX && x + s.width > bounds.maxX {
                y += row + spacing
                x = bounds.minX
                row = 0
            }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            row = max(row, s.height)
        }
    }
}

/// Round progress ring with a percent label.
struct ProgressRing: View {
    let percent: Int
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            Circle().stroke(Theme.rule, lineWidth: size > 50 ? 6 : 4)
            Circle()
                .trim(from: 0, to: CGFloat(percent) / 100)
                .stroke(
                    AngularGradient(colors: [Theme.blue, Theme.accent], center: .center,
                                    startAngle: .degrees(0), endAngle: .degrees(360 * Double(max(percent, 1)) / 100)),
                    style: StrokeStyle(lineWidth: size > 50 ? 6 : 4, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.smooth, value: percent)
            Text("\(percent)%")
                .font(.system(size: size * 0.26, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.ink)
                .contentTransition(.numericText())
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel("\(percent) percent outlined")
    }
}

/// Empty-state card with an action.
struct EmptyCard: View {
    let title: String
    let message: String
    let systemImage: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.blue)
            Text(title).font(Theme.title).foregroundStyle(Theme.ink)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
            Button(actionTitle, action: action)
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .indexCard()
    }
}
