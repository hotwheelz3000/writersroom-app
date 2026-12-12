import SwiftUI
import UIKit

/// Writers Room look: a midnight-navy writers' room board with dark index cards.
/// Red top rule on every card, New York serif titles, typewriter scene text.
/// The app is always dark.
enum Theme {
    static func hex(_ value: UInt32, _ alpha: Double = 1) -> Color {
        Color(UIColor(hex: value)).opacity(alpha)
    }

    /// Screen background: midnight navy.
    static let board = hex(0x0B1426)
    /// A lighter navy for grouped areas and fields.
    static let well = hex(0x0F1B33)
    /// Card surface.
    static let card = hex(0x16233F)
    /// Raised card highlight (top edge).
    static let cardEdge = hex(0x22335A)
    /// Hairlines.
    static let rule = hex(0x26365C)
    /// The index-card red, also the app tint.
    static let accent = hex(0xF0565D)
    /// Secondary blue accent.
    static let blue = hex(0x6EA3FF)
    /// Tip note.
    static let tip = hex(0x1C3260)
    static let tipText = hex(0xB9D0FF)
    static let muted = hex(0x8E9DBB)
    static let ink = hex(0xEEF2FA)

    static let characterColors: [Color] = [
        hex(0x6EA3FF), hex(0xF0656B), hex(0x4CC98E), hex(0xB48CFF),
        hex(0xF5A855), hex(0x4CC6D2), hex(0xF07AB2), hex(0xD9D46A),
    ]

    static func color(for index: Int) -> Color {
        let n = characterColors.count
        return characterColors[((index % n) + n) % n]
    }

    // Type
    static let largeTitle = Font.system(.largeTitle, design: .serif).weight(.bold)
    static let title = Font.system(.title2, design: .serif).weight(.semibold)
    static let cardTitle = Font.system(.headline, design: .serif)
    static let script = Font.system(.callout, design: .monospaced)
    static let label = Font.caption.weight(.semibold)

    /// Navy bars with serif titles, set once at launch.
    @MainActor
    static func applyAppearance() {
        func serif(_ style: UIFont.TextStyle, _ weight: UIFont.Weight) -> UIFont {
            let base = UIFont.preferredFont(forTextStyle: style)
            let bold = base.fontDescriptor.addingAttributes([.traits: [UIFontDescriptor.TraitKey.weight: weight]])
            let desc = bold.withDesign(.serif) ?? bold
            return UIFont(descriptor: desc, size: base.pointSize)
        }
        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.largeTitleTextAttributes = [.font: serif(.largeTitle, .bold), .foregroundColor: UIColor(hex: 0xEEF2FA)]
        nav.titleTextAttributes = [.font: serif(.headline, .semibold), .foregroundColor: UIColor(hex: 0xEEF2FA)]
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        scrolled.backgroundColor = UIColor(hex: 0x0B1426).withAlphaComponent(0.6)
        scrolled.largeTitleTextAttributes = nav.largeTitleTextAttributes
        scrolled.titleTextAttributes = nav.titleTextAttributes
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// An index card: navy surface, coloured rule on top, soft depth.
struct IndexCard: ViewModifier {
    var rule: Color = Theme.accent
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        content
            .padding(padding)
            .padding(.top, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                shape.fill(
                    LinearGradient(colors: [Theme.cardEdge.opacity(0.55), Theme.card], startPoint: .top,
                                   endPoint: .init(x: 0.5, y: 0.35))
                )
            }
            .overlay(alignment: .top) {
                Rectangle().fill(rule).frame(height: 3)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
            .shadow(color: .black.opacity(0.35), radius: 14, y: 8)
    }
}

extension View {
    func indexCard(rule: Color = Theme.accent, padding: CGFloat = 16) -> some View {
        modifier(IndexCard(rule: rule, padding: padding))
    }

    /// Navy board behind a scrolling screen, with a soft glow at the top.
    func boardBackground() -> some View {
        scrollContentBackground(.hidden).background { BoardBackground() }
    }
}

struct BoardBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.board
            RadialGradient(colors: [Theme.hex(0x1D3566, 0.55), .clear], center: .top, startRadius: 0, endRadius: 520)
                .frame(height: 520)
        }
        .ignoresSafeArea()
    }
}

/// Springy press feedback for card-like buttons.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
