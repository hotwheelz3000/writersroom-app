import AppCore
import SwiftData
import SwiftUI

/// Search everything (Rust core): show, characters, episodes and every scene.
struct SearchView: View {
    @Environment(Router.self) private var router
    @Query private var shows: [ShowInfo]
    @Query(sort: \StoryCharacter.position) private var characters: [StoryCharacter]
    @Query(sort: \Episode.position) private var episodes: [Episode]
    @State private var query = ""

    var body: some View {
        NavigationStack {
            let hits = results
            List {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Section {
                        TipNote(text: "Search scenes, characters and notes. Every word you type has to match.")
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                } else if hits.isEmpty {
                    ContentUnavailableView.search(text: query)
                        .listRowBackground(Color.clear)
                } else {
                    Section("\(hits.count) result\(hits.count == 1 ? "" : "s")") {
                        ForEach(Array(hits.enumerated()), id: \.offset) { _, hit in
                            Button { open(hit) } label: { HitRow(hit: hit) }
                                .listRowBackground(Theme.card)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .boardBackground()
            .navigationTitle("Search")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Scenes, characters, notes")
        }
    }

    private var results: [SearchHit] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return [] }
        return searchOutline(outline: Core.outline(show: shows.first, characters: characters, episodes: episodes),
                             query: q)
    }

    private func open(_ hit: SearchHit) {
        switch hit.kind {
        case .show:
            router.tab = .show
        case .character:
            if let c = characters.first(where: { $0.uid == hit.id }) { router.open(character: c) }
        case .episode:
            if let e = episodes.first(where: { $0.uid == hit.id }) { router.open(episode: e) }
        case .scene:
            if let e = episodes.first(where: { $0.uid == hit.episodeId }) { router.open(episode: e, sceneUID: hit.id) }
        }
    }
}

private struct HitRow: View {
    let hit: SearchHit

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(Theme.accent)
                .frame(width: 28, height: 28)
                .background(Theme.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(hit.title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                Text(hit.snippet)
                    .font(hit.kind == .scene ? Theme.script : .subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch hit.kind {
        case .show: "tv"
        case .character: "person"
        case .episode: "rectangle.stack"
        case .scene: "text.alignleft"
        }
    }
}
