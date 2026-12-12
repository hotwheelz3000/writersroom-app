import AppCore
import Foundation
import SwiftData

/// Bridge between the SwiftData models and the Rust core (rust/src/lib.rs).
@MainActor
enum Core {
    static let actCount = 4
    static let guides: [ActGuide] = actGuides()

    static func actName(_ act: Int) -> String {
        guides.indices.contains(act) ? guides[act].name : "Act \(act + 1)"
    }

    static func actShortName(_ act: Int) -> String {
        actName(act).components(separatedBy: " · ").first ?? actName(act)
    }

    static func actTitle(_ act: Int) -> String {
        actName(act).components(separatedBy: " · ").last ?? ""
    }

    static func actTip(_ act: Int) -> String {
        guides.indices.contains(act) ? guides[act].tip : ""
    }

    static func scene(_ s: StoryScene) -> CoreScene {
        CoreScene(id: s.uid, act: UInt8(clamping: s.act), text: s.text, who: s.who, change: s.change)
    }

    static func episode(_ e: Episode) -> CoreEpisode {
        CoreEpisode(id: e.uid, title: e.title, scenes: e.orderedScenes.map(scene))
    }

    static func character(_ c: StoryCharacter) -> CoreCharacter {
        CoreCharacter(id: c.uid, name: c.name, role: c.role, want: c.want, flaw: c.flaw,
                      relationships: c.relationships)
    }

    static func outline(_ show: ShowInfo) -> CoreOutline {
        CoreOutline(
            show: CoreShow(title: show.title, logline: show.logline, engine: show.engine, notes: show.notes),
            characters: show.sortedCharacters.map(character),
            episodes: show.sortedEpisodes.map(episode)
        )
    }

    static func progress(_ e: Episode) -> EpisodeProgress {
        episodeProgress(episode: episode(e))
    }

    static func gaps(_ c: StoryCharacter) -> [String] {
        characterGaps(character: character(c))
    }

    /// Adds an outline (from import) to the library as a new show.
    @discardableResult
    static func insert(_ o: CoreOutline, in context: ModelContext) -> ShowInfo {
        let show = ShowInfo(title: o.show.title, logline: o.show.logline, engine: o.show.engine, notes: o.show.notes)
        context.insert(show)
        for (i, c) in o.characters.enumerated() {
            let ch = StoryCharacter(name: c.name, role: c.role, want: c.want, flaw: c.flaw,
                                    relationships: c.relationships,
                                    colorIndex: i % Theme.characterColors.count, position: Double(i))
            context.insert(ch)
            ch.show = show
        }
        for (i, e) in o.episodes.enumerated() {
            let ep = Episode(title: e.title, position: Double(i))
            context.insert(ep)
            ep.show = show
            for (j, s) in e.scenes.enumerated() {
                let scene = StoryScene(text: s.text, who: s.who, change: s.change,
                                       act: Int(min(s.act, 3)), position: Double(j))
                context.insert(scene)
                scene.episode = ep
            }
        }
        try? context.save()
        return show
    }

    /// A blank show with one empty pilot.
    @discardableResult
    static func newShow(in context: ModelContext) -> ShowInfo {
        let show = ShowInfo()
        context.insert(show)
        let pilot = Episode(title: "Pilot", position: 0)
        context.insert(pilot)
        pilot.show = show
        try? context.save()
        return show
    }

    /// Deletes a show and everything in it, one object at a time (bulk deletes
    /// can be refused when scenes are linked to episodes).
    static func delete(_ show: ShowInfo, in context: ModelContext) {
        for e in show.episodes {
            for s in e.scenes { context.delete(s) }
            context.delete(e)
        }
        for c in show.characters { context.delete(c) }
        context.delete(show)
        try? context.save()
    }

    /// Version 1.0 build 1 kept one show with loose characters and episodes.
    /// Gives any loose ones to the first show.
    static func adoptLoose(in context: ModelContext) {
        let shows = (try? context.fetch(FetchDescriptor<ShowInfo>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        let chars = (try? context.fetch(FetchDescriptor<StoryCharacter>())) ?? []
        let eps = (try? context.fetch(FetchDescriptor<Episode>())) ?? []
        let loose = (chars.filter { $0.show == nil }, eps.filter { $0.show == nil })
        guard !loose.0.isEmpty || !loose.1.isEmpty else { return }
        let owner: ShowInfo
        if let first = shows.first {
            owner = first
        } else {
            owner = ShowInfo()
            context.insert(owner)
        }
        loose.0.forEach { $0.show = owner }
        loose.1.forEach { $0.show = owner }
        try? context.save()
    }
}
