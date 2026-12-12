import AppCore
import SwiftData
import SwiftUI
import UIKit

/// My Shows: every saved show as a card. New show, import, swipe to delete (with Undo).
struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    @Query(sort: \ShowInfo.openedAt, order: .reverse) private var shows: [ShowInfo]
    @State private var pendingDelete: ShowInfo?
    @State private var deleteTask: Task<Void, Never>?
    @State private var message: String?

    private var visible: [ShowInfo] { shows.filter { $0 !== pendingDelete } }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button(action: newShow) {
                        HStack(spacing: 14) {
                            Image(systemName: "plus")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 46, height: 46)
                                .background(Theme.accent, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("New show").font(Theme.cardTitle).foregroundStyle(Theme.ink)
                                Text("Start with a blank show and a pilot").font(.subheadline)
                                    .foregroundStyle(Theme.muted)
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Theme.accent.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [7, 6]))
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressableStyle())
                    .plainRow()
                }

                Section {
                    ForEach(visible) { show in
                        Button { router.open(show) } label: { ShowCardRow(show: show) }
                            .buttonStyle(PressableStyle())
                            .plainRow()
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) { scheduleDelete(show) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .contextMenu {
                                Button { router.open(show) } label: { Label("Open", systemImage: "arrow.up.right") }
                                Button(role: .destructive) { scheduleDelete(show) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    if !visible.isEmpty {
                        Text("\(visible.count) show\(visible.count == 1 ? "" : "s")")
                            .font(Theme.label)
                            .foregroundStyle(Theme.muted)
                            .textCase(nil)
                    }
                }
            }
            .listStyle(.plain)
            .listRowSpacing(12)
            .boardBackground()
            .navigationTitle("My shows")
            .onDisappear { finishDelete() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button(action: newShow) { Label("New show", systemImage: "plus") }
                        Button(action: importFromClipboard) {
                            Label("Import from the web page", systemImage: "arrow.down.doc")
                        }
                    } label: {
                        Label("Add", systemImage: "plus.circle")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let show = pendingDelete {
                    UndoBar(text: "Deleted \(show.displayTitle)") { undoDelete() }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .alert(message ?? "", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private func newShow() {
        router.open(Core.newShow(in: context))
    }

    private func scheduleDelete(_ show: ShowInfo) {
        finishDelete()
        withAnimation(.snappy) { pendingDelete = show }
        deleteTask = Task {
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            finishDelete()
        }
    }

    private func finishDelete() {
        deleteTask?.cancel()
        deleteTask = nil
        if let show = pendingDelete {
            if router.showUID == show.uid { router.showUID = nil }
            Core.delete(show, in: context)
            withAnimation(.snappy) { pendingDelete = nil }
        }
    }

    private func undoDelete() {
        deleteTask?.cancel()
        deleteTask = nil
        withAnimation(.snappy) { pendingDelete = nil }
    }

    private func importFromClipboard() {
        guard let text = UIPasteboard.general.string, !text.isEmpty else {
            message = "Nothing copied yet. Tap Copy backup on the web page first."
            return
        }
        do {
            let outline = try importWebBackup(json: text)
            router.open(Core.insert(outline, in: context))
        } catch {
            message = "The copied text isn't an Outline builder backup."
        }
    }
}

private struct ShowCardRow: View {
    let show: ShowInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(show.displayTitle)
                .font(Theme.title)
                .foregroundStyle(Theme.ink)
            if !show.logline.isEmpty {
                Text(show.logline)
                    .font(Theme.script)
                    .foregroundStyle(Theme.muted)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            HStack(spacing: 14) {
                stat("person.2", show.characters.count)
                stat("rectangle.stack", show.episodes.count)
                stat("text.alignleft", show.sceneCount)
                Spacer()
                Text(show.openedAt, format: .relative(presentation: .named))
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            .padding(.top, 2)
            if !show.characters.isEmpty {
                HStack(spacing: -6) {
                    ForEach(show.sortedCharacters.prefix(6)) { c in
                        Text(String(c.name.first ?? "?").uppercased())
                            .font(.system(.caption2, design: .serif).weight(.bold))
                            .foregroundStyle(Theme.color(for: c.colorIndex))
                            .frame(width: 26, height: 26)
                            .background(Theme.card, in: Circle())
                            .overlay(Circle().fill(Theme.color(for: c.colorIndex).opacity(0.18)))
                            .overlay(Circle().strokeBorder(Theme.card, lineWidth: 2))
                    }
                }
                .accessibilityHidden(true)
            }
        }
        .indexCard()
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the show")
    }

    private func stat(_ icon: String, _ n: Int) -> some View {
        Label("\(n)", systemImage: icon)
            .font(.caption.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(Theme.muted)
    }
}

/// Floating bar with an Undo button.
struct UndoBar: View {
    let text: String
    let undo: () -> Void

    var body: some View {
        HStack {
            Text(text).font(.subheadline).lineLimit(1).foregroundStyle(Theme.ink)
            Spacer()
            Button("Undo", action: undo).font(.subheadline.weight(.bold)).foregroundStyle(Theme.accent)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.08)))
        .shadow(color: .black.opacity(0.4), radius: 16, y: 8)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}

extension View {
    /// A list row with no background or separator, for card rows.
    func plainRow() -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
    }
}
