import AppCore
import SwiftData
import SwiftUI
import UIKit

struct ShowView: View {
    @Environment(Router.self) private var router
    @Bindable var show: ShowInfo

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    statsCard
                    ShowCard(show: show)
                    TipNote(text: "Order that works: logline, then characters, then the pilot one act at a time.")
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 24)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .boardBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(show.displayTitle)
            .toolbar {
                LibraryButton(router: router)
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: exportText(outline: Core.outline(show)), subject: Text(show.displayTitle)) {
                        Label("Share outline", systemImage: "square.and.arrow.up")
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { hideKeyboard() }.fontWeight(.semibold)
                }
            }
        }
    }

    private var statsCard: some View {
        HStack(spacing: 10) {
            stat(show.characters.count, "Characters", "person.2", tab: .characters)
            stat(show.episodes.count, "Episodes", "rectangle.stack", tab: .episodes)
            stat(show.sceneCount, "Scenes", "text.alignleft", tab: .episodes)
        }
    }

    private func stat(_ value: Int, _ label: String, _ icon: String, tab: Router.Tab) -> some View {
        Button {
            router.tab = tab
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.blue)
                Text("\(value)")
                    .font(.system(.title, design: .serif).weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(Theme.ink)
                Text(label).font(.caption).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.06)))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(value) \(label)")
        .accessibilityHint("Opens \(label)")
    }
}

/// Title, logline, engine and notes, edited in place.
private struct ShowCard: View {
    @Bindable var show: ShowInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            CardField(label: "Title", text: $show.title, prompt: "Night shift", serifTitle: true)
            CardField(label: "Logline", text: $show.logline,
                      prompt: "One sentence: who, what they want, what's in the way", multiline: true, script: true)
            TipNote(text: "Who is it about, what do they want, and what's stopping them? Keep it to one sentence.")
            CardField(label: "Episode engine", text: $show.engine,
                      prompt: "What creates a new story every week?", multiline: true, script: true)
            TipNote(text: "The engine keeps episodes coming: a workplace, a case of the week, a rivalry.")
            CardField(label: "Notes", text: $show.notes, prompt: "Tone, shows it feels like, ideas for later",
                      multiline: true)
        }
        .indexCard()
    }
}

@MainActor
func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}
