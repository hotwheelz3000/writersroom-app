import SwiftData
import SwiftUI

@main
struct WritersRoomApp: App {
    init() {
        Theme.applyAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(Theme.accent)
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: [ShowInfo.self, StoryCharacter.self, Episode.self, StoryScene.self])
    }
}

/// Which show is open, which tab, and requests from one screen to open another.
@MainActor
@Observable
final class Router {
    enum Tab: Hashable { case show, characters, episodes, search }

    /// The open show (nil shows the library). Remembered between launches.
    var showUID: String? = UserDefaults.standard.string(forKey: "openShow") {
        didSet { UserDefaults.standard.set(showUID, forKey: "openShow") }
    }
    var tab: Tab = .show
    var episodesPath = NavigationPath()
    var charactersPath = NavigationPath()
    /// A scene to open in the editor once its episode board shows.
    var pendingSceneUID: String?

    func open(_ show: ShowInfo) {
        show.openedAt = .now
        episodesPath = NavigationPath()
        charactersPath = NavigationPath()
        tab = .show
        showUID = show.uid
    }

    func closeShow() {
        showUID = nil
    }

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
    @Query(sort: \ShowInfo.openedAt, order: .reverse) private var shows: [ShowInfo]
    @AppStorage("seeded") private var seeded = false
    @State private var router = Router()

    var body: some View {
        Group {
            if let show = shows.first(where: { $0.uid == router.showUID }) {
                ShowTabs(show: show)
                    .id(show.uid)
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            } else {
                LibraryView()
                    .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.3), value: router.showUID)
        .environment(router)
        .task {
            Core.adoptLoose(in: context)
            if !seeded && shows.isEmpty {
                let sample = Sample.insert(into: context)
                router.open(sample)
            }
            seeded = true
        }
    }
}

/// The four tabs for one open show.
struct ShowTabs: View {
    @Environment(Router.self) private var router
    let show: ShowInfo

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            ShowView(show: show)
                .tabItem { Label("Show", systemImage: "tv") }
                .tag(Router.Tab.show)
            CharactersView(show: show)
                .tabItem { Label("Characters", systemImage: "person.2") }
                .tag(Router.Tab.characters)
            EpisodesView(show: show)
                .tabItem { Label("Episodes", systemImage: "rectangle.stack") }
                .tag(Router.Tab.episodes)
            SearchView(show: show)
                .tabItem { Label("Search", systemImage: "magnifyingglass") }
                .tag(Router.Tab.search)
        }
    }
}

/// "My Shows" button for the top-left of each tab.
struct LibraryButton: ToolbarContent {
    let router: Router

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                router.closeShow()
            } label: {
                Label("My shows", systemImage: "square.grid.2x2")
            }
            .accessibilityLabel("My shows")
        }
    }
}
