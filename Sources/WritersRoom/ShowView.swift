import AppCore
import SwiftData
import SwiftUI
import UIKit

struct ShowView: View {
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    @Query private var shows: [ShowInfo]
    @Query(sort: \StoryCharacter.position) private var characters: [StoryCharacter]
    @Query(sort: \Episode.position) private var episodes: [Episode]
    @State private var confirmFresh = false
    @State private var confirmImport = false
    @State private var pendingImport: CoreOutline?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let show = shows.first {
                        ShowCard(show: show)
                        statsCard
                        toolsCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .boardBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(shows.first?.title.isEmpty == false ? (shows.first?.title ?? "") : "Your show")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: outlineText, subject: Text(shows.first?.title ?? "Outline")) {
                        Label("Share outline", systemImage: "square.and.arrow.up")
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { hideKeyboard() }
                }
            }
            .confirmationDialog("Clear everything and start a blank show?", isPresented: $confirmFresh,
                                titleVisibility: .visible) {
                Button("Start fresh", role: .destructive) {
                    try? Core.startFresh(in: context)
                }
            } message: {
                Text("Your show, characters and episodes will be deleted. This can't be undone.")
            }
            .confirmationDialog("Replace your outline with the copied backup?", isPresented: $confirmImport,
                                titleVisibility: .visible) {
                Button("Replace", role: .destructive) {
                    if let o = pendingImport {
                        try? Core.replaceAll(with: o, in: context)
                        message = "Imported \(o.characters.count) characters and \(o.episodes.count) episodes."
                    }
                }
            } message: {
                Text("Everything in the app now is swapped for the backup from the web page.")
            }
            .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private var outlineText: String {
        exportText(outline: Core.outline(show: shows.first, characters: characters, episodes: episodes))
    }

    private var sceneCount: Int { episodes.reduce(0) { $0 + $1.scenes.count } }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Where you are").font(Theme.cardTitle)
            HStack(spacing: 10) {
                stat("\(characters.count)", "Characters", tab: .characters)
                stat("\(episodes.count)", "Episodes", tab: .episodes)
                stat("\(sceneCount)", "Scenes", tab: .episodes)
            }
            TipNote(text: "Order that works: logline, then characters, then the pilot one act at a time.")
        }
        .indexCard(rule: Theme.characterColors[0])
    }

    private func stat(_ value: String, _ label: String, tab: Router.Tab) -> some View {
        Button {
            router.tab = tab
        } label: {
            VStack(spacing: 2) {
                Text(value)
                    .font(.system(.title, design: .serif).weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(label).font(.caption).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Theme.board, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PressableStyle())
        .foregroundStyle(.primary)
        .accessibilityLabel("\(value) \(label)")
        .accessibilityHint("Opens \(label)")
    }

    private var toolsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Tools").font(Theme.cardTitle).padding(.bottom, 6)
            ShareLink(item: outlineText, subject: Text(shows.first?.title ?? "Outline")) {
                toolRow("Share the full outline", "doc.plaintext")
            }
            Divider()
            Button {
                importFromClipboard()
            } label: {
                toolRow("Import from the web page", "arrow.down.doc")
            }
            Divider()
            Button(role: .destructive) {
                confirmFresh = true
            } label: {
                toolRow("Start fresh", "trash")
            }
            Text("To bring over work from the Outline builder web page, tap Copy backup there, then Import here.")
                .font(.caption)
                .foregroundStyle(Theme.muted)
                .padding(.top, 8)
        }
        .indexCard(rule: Theme.muted)
    }

    private func toolRow(_ title: String, _ icon: String) -> some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func importFromClipboard() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            message = "Nothing copied yet. Tap Copy backup on the web page first."
            return
        }
        do {
            pendingImport = try importWebBackup(json: text)
            confirmImport = true
        } catch {
            message = "The copied text isn't an Outline builder backup."
        }
    }
}

/// Title, logline, engine and notes, edited in place.
private struct ShowCard: View {
    @Bindable var show: ShowInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            CardField(label: "Title", text: $show.title, prompt: "Night shift")
                .font(Theme.title)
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
