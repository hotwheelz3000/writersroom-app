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

    static func outline(show: ShowInfo?, characters: [StoryCharacter], episodes: [Episode]) -> CoreOutline {
        CoreOutline(
            show: CoreShow(title: show?.title ?? "", logline: show?.logline ?? "",
                           engine: show?.engine ?? "", notes: show?.notes ?? ""),
            characters: characters.sorted { $0.position < $1.position }.map(character),
            episodes: episodes.sorted { $0.position < $1.position }.map(episode)
        )
    }

    static func progress(_ e: Episode) -> EpisodeProgress {
        episodeProgress(episode: episode(e))
    }

    static func gaps(_ c: StoryCharacter) -> [String] {
        characterGaps(character: character(c))
    }

    /// Replaces everything in the store with an outline (used by import).
    static func replaceAll(with o: CoreOutline, in context: ModelContext) throws {
        try wipe(context)
        context.insert(ShowInfo(title: o.show.title, logline: o.show.logline,
                                engine: o.show.engine, notes: o.show.notes))
        for (i, c) in o.characters.enumerated() {
            context.insert(StoryCharacter(name: c.name, role: c.role, want: c.want, flaw: c.flaw,
                                          relationships: c.relationships,
                                          colorIndex: i % Theme.characterColors.count, position: Double(i)))
        }
        for (i, e) in o.episodes.enumerated() {
            let ep = Episode(title: e.title, position: Double(i))
            context.insert(ep)
            for (j, s) in e.scenes.enumerated() {
                let scene = StoryScene(text: s.text, who: s.who, change: s.change,
                                       act: Int(min(s.act, 3)), position: Double(j))
                context.insert(scene)
                scene.episode = ep
            }
        }
        try context.save()
    }

    static func wipe(_ context: ModelContext) throws {
        try context.delete(model: StoryScene.self)
        try context.delete(model: Episode.self)
        try context.delete(model: StoryCharacter.self)
        try context.delete(model: ShowInfo.self)
        try context.save()
    }

    /// A blank show with one empty pilot.
    static func startFresh(in context: ModelContext) throws {
        try wipe(context)
        context.insert(ShowInfo())
        context.insert(Episode(title: "Pilot", position: 0))
        try context.save()
    }
}
