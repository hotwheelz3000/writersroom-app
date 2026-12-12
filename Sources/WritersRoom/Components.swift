import SwiftUI

/// Sticky-note writing tip.
struct TipNote: View {
    let text: String

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "lightbulb")
        }
        .font(.subheadline)
        .foregroundStyle(Theme.tipText)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.tip, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(Theme.label)
                .foregroundStyle(Theme.muted)
            TextField(prompt, text: $text, axis: multiline ? .vertical : .horizontal)
                .font(script ? Theme.script : .body)
                .lineLimit(multiline ? 2...8 : 1...1)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Theme.board, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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
        .background(selected ? color.opacity(0.14) : Color.clear, in: Capsule())
        .overlay(Capsule().strokeBorder(selected ? color.opacity(0.35) : Theme.rule, lineWidth: 1))
        .foregroundStyle(selected ? .primary : .secondary)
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
            Circle().stroke(Theme.rule, lineWidth: 4)
            Circle()
                .trim(from: 0, to: CGFloat(percent) / 100)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(percent)%")
                .font(.system(size: size * 0.26, weight: .semibold, design: .rounded))
                .monospacedDigit()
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
                .foregroundStyle(Theme.accent)
            Text(title).font(Theme.title)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
            Button(actionTitle, action: action)
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
        }
        .padding(24)
        .indexCard()
    }
}
