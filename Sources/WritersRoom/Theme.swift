import SwiftUI
import UIKit

/// Writers Room look: a warm writers'-room board with index cards.
/// Paper-white cards with a red top rule, serif titles, typewriter scene text.
enum Theme {
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }

    /// Screen background.
    static let board = dynamic(0xF3EEE6, 0x141210)
    /// Card surface.
    static let card = dynamic(0xFFFDF8, 0x221F1B)
    /// Lines and hairlines on cards.
    static let rule = dynamic(0xE6DDCF, 0x35302A)
    /// The index-card red, also the app tint.
    static let accent = dynamic(0xC8323A, 0xF0565D)
    /// Sticky-note tip background and text.
    static let tip = dynamic(0xFFF1B8, 0x3A3418)
    static let tipText = dynamic(0x4A3C06, 0xF4E39A)
    static let muted = dynamic(0x75695B, 0xA89C8C)

    static let characterColors: [Color] = [
        dynamic(0x2F6FD6, 0x6EA3FF), dynamic(0xC8323A, 0xF0656B), dynamic(0x1F8A5B, 0x4CC98E),
        dynamic(0x8A4FD8, 0xB48CFF), dynamic(0xD6801F, 0xF5A855), dynamic(0x0F8C99, 0x4CC6D2),
        dynamic(0xC2407F, 0xF07AB2), dynamic(0x6B6B2F, 0xB5B565),
    ]

    static func color(for index: Int) -> Color {
        characterColors[((index % characterColors.count) + characterColors.count) % characterColors.count]
    }

    // Type
    static let largeTitle = Font.system(.largeTitle, design: .serif).weight(.bold)
    static let title = Font.system(.title2, design: .serif).weight(.semibold)
    static let cardTitle = Font.system(.headline, design: .serif)
    static let script = Font.system(.callout, design: .monospaced)
    static let label = Font.footnote.weight(.semibold)
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// An index card: paper surface, red rule on top, soft shadow.
struct IndexCard: ViewModifier {
    var rule: Color = Theme.accent
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(alignment: .top) {
                UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14, style: .continuous)
                    .fill(rule)
                    .frame(height: 4)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.rule, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.06), radius: 1, y: 1)
            .shadow(color: .black.opacity(0.07), radius: 10, y: 6)
    }
}

extension View {
    func indexCard(rule: Color = Theme.accent, padding: CGFloat = 16) -> some View {
        modifier(IndexCard(rule: rule, padding: padding))
    }

    /// Board background behind a scrolling screen.
    func boardBackground() -> some View {
        scrollContentBackground(.hidden).background(Theme.board.ignoresSafeArea())
    }
}

/// Springy press feedback for card-like buttons.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
