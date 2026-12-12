import Foundation
import SwiftData

/// The show itself: title, logline, the engine that keeps episodes coming, notes.
/// The app keeps exactly one.
@Model
final class ShowInfo {
    var title: String = ""
    var logline: String = ""
    var engine: String = ""
    var notes: String = ""

    init(title: String = "", logline: String = "", engine: String = "", notes: String = "") {
        self.title = title
        self.logline = logline
        self.engine = engine
        self.notes = notes
    }
}

/// A character. Named StoryCharacter so it never clashes with Swift's Character.
@Model
final class StoryCharacter {
    var uid: String = UUID().uuidString
    var name: String = ""
    var role: String = ""
    var want: String = ""
    var flaw: String = ""
    var relationships: String = ""
    var colorIndex: Int = 0
    var position: Double = 0

    init(name: String = "", role: String = "", want: String = "", flaw: String = "",
         relationships: String = "", colorIndex: Int = 0, position: Double = 0) {
        self.name = name
        self.role = role
        self.want = want
        self.flaw = flaw
        self.relationships = relationships
        self.colorIndex = colorIndex
        self.position = position
    }
}

@Model
final class Episode {
    var uid: String = UUID().uuidString
    var title: String = ""
    var position: Double = 0
    @Relationship(deleteRule: .cascade, inverse: \StoryScene.episode)
    var scenes: [StoryScene] = []

    init(title: String = "", position: Double = 0) {
        self.title = title
        self.position = position
    }

    /// Scenes of one act, in order.
    func actScenes(_ act: Int) -> [StoryScene] {
        scenes.filter { $0.act == act }.sorted { $0.position < $1.position }
    }

    /// All scenes in story order.
    var orderedScenes: [StoryScene] {
        scenes.sorted { ($0.act, $0.position) < ($1.act, $1.position) }
    }
}

/// A scene card. Named StoryScene so it never clashes with SwiftUI's Scene.
@Model
final class StoryScene {
    var uid: String = UUID().uuidString
    var text: String = ""
    var who: String = ""
    var change: String = ""
    var act: Int = 0
    var position: Double = 0
    var episode: Episode?

    init(text: String = "", who: String = "", change: String = "", act: Int = 0, position: Double = 0) {
        self.text = text
        self.who = who
        self.change = change
        self.act = act
        self.position = position
    }

    /// Names listed in "who", split on commas.
    var people: [String] {
        who.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
}
