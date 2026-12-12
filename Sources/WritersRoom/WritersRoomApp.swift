import SwiftData
import SwiftUI

@main
struct WritersRoomApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(Theme.accent)
        }
        .modelContainer(for: [ShowInfo.self, StoryCharacter.self, Episode.self, StoryScene.self])
    }
}

/// Things one screen can ask another to open (from Search).
@MainActor
@Observable
final class Router {
    enum Tab: Hashable { case show, characters, episodes, search }
    var tab: Tab = .show
    var episodesPath = NavigationPath()
    var charactersPath = NavigationPath()
    /// A scene to open in the editor once its episode board shows.
    var pendingSceneUID: String?

    func open(episode: Episode, sceneUID: String? = nil) {
        pendingSceneUID = sceneUID
        episodesPath = NavigationPath()
        episodesPath.append(episode)
        tab = .episodes
    }

    func open(character: StoryCharacter) {
        charactersPath = NavigationPath()
        charactersPath.append(character)
        tab = .characters
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var shows: [ShowInfo]
    @AppStorage("seeded") private var seeded = false
    @State private var router = Router()

    var body: some View {
        TabView(selection: $router.tab) {
            ShowView()
                .tabItem { Label("Show", systemImage: "tv") }
                .tag(Router.Tab.show)
            CharactersView()
                .tabItem { Label("Characters", systemImage: "person.2") }
                .tag(Router.Tab.characters)
            EpisodesView()
                .tabItem { Label("Episodes", systemImage: "rectangle.stack") }
                .tag(Router.Tab.episodes)
            SearchView()
                .tabItem { Label("Search", systemImage: "magnifyingglass") }
                .tag(Router.Tab.search)
        }
        .environment(router)
        .task {
            if !seeded && shows.isEmpty {
                Sample.insert(into: context)
            } else if shows.isEmpty {
                context.insert(ShowInfo())
            }
            seeded = true
        }
    }
}
