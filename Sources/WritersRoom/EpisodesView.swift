import SwiftData
import SwiftUI

struct EpisodesView: View {
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    @Query(sort: \Episode.position) private var episodes: [Episode]

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.episodesPath) {
            List {
                if episodes.isEmpty {
                    EmptyCard(title: "No episodes yet", message: "Start with the pilot. It sets up the whole show.",
                              systemImage: "rectangle.stack.badge.plus", actionTitle: "Add pilot", action: add)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                ForEach(Array(episodes.enumerated()), id: \.element.id) { i, e in
                    NavigationLink(value: e) {
                        EpisodeRow(number: i + 1, episode: e)
                    }
                    .listRowBackground(Theme.card)
                }
                .onDelete { idx in
                    withAnimation { idx.map { episodes[$0] }.forEach(context.delete) }
                }
                .onMove(perform: move)
            }
            .listStyle(.insetGrouped)
            .boardBackground()
            .navigationTitle("Episodes")
            .navigationDestination(for: Episode.self) { EpisodeBoard(episode: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !episodes.isEmpty { EditButton() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: add) { Label("New episode", systemImage: "plus") }
                }
            }
        }
    }

    private func add() {
        let e = Episode(title: episodes.isEmpty ? "Pilot" : "Episode \(episodes.count + 1)",
                        position: (episodes.last?.position ?? -1) + 1)
        context.insert(e)
        router.episodesPath.append(e)
    }

    private func move(_ from: IndexSet, _ to: Int) {
        var list = episodes
        list.move(fromOffsets: from, toOffset: to)
        for (i, e) in list.enumerated() { e.position = Double(i) }
    }
}

private struct EpisodeRow: View {
    let number: Int
    let episode: Episode

    var body: some View {
        let p = Core.progress(episode)
        HStack(spacing: 14) {
            ProgressRing(percent: Int(p.percent))
            VStack(alignment: .leading, spacing: 3) {
                Text("Episode \(number)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.muted)
                Text(episode.title.isEmpty ? "Untitled" : episode.title)
                    .font(Theme.cardTitle)
                Text(p.nextStep)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
