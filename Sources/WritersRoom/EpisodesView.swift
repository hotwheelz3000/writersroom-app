import SwiftData
import SwiftUI

struct EpisodesView: View {
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    let show: ShowInfo

    private var episodes: [Episode] { show.sortedEpisodes }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.episodesPath) {
            List {
                if episodes.isEmpty {
                    EmptyCard(title: "No episodes yet", message: "Start with the pilot. It sets up the whole show.",
                              systemImage: "rectangle.stack.badge.plus", actionTitle: "Add pilot", action: add)
                        .plainRow()
                }
                ForEach(Array(episodes.enumerated()), id: \.element.id) { i, e in
                    EpisodeRow(number: i + 1, episode: e)
                        .background(NavigationLink(value: e) { EmptyView() }.opacity(0))
                        .plainRow()
                }
                .onDelete { idx in
                    withAnimation { idx.map { episodes[$0] }.forEach(context.delete) }
                }
                .onMove(perform: move)
            }
            .listStyle(.plain)
            .listRowSpacing(10)
            .boardBackground()
            .navigationTitle("Episodes")
            .navigationDestination(for: Episode.self) { EpisodeBoard(episode: $0) }
            .toolbar {
                LibraryButton(router: router)
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if episodes.count > 1 { EditButton() }
                    Button(action: add) { Label("New episode", systemImage: "plus") }
                }
            }
        }
    }

    private func add() {
        let e = Episode(title: episodes.isEmpty ? "Pilot" : "Episode \(episodes.count + 1)",
                        position: (episodes.last?.position ?? -1) + 1)
        context.insert(e)
        e.show = show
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
                    .foregroundStyle(Theme.blue)
                    .textCase(.uppercase)
                Text(episode.title.isEmpty ? "Untitled" : episode.title)
                    .font(Theme.title)
                    .foregroundStyle(Theme.ink)
                Text(p.nextStep)
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
        }
        .indexCard(rule: Theme.blue, padding: 14)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
