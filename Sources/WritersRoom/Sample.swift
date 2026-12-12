import SwiftData

/// The Night shift sample show loaded on first launch, so the app opens mid-use.
@MainActor
enum Sample {
    @discardableResult
    static func insert(into context: ModelContext) -> ShowInfo {
        let show = ShowInfo(
            title: "Night shift",
            logline: "A broke line cook takes over a failing 24-hour diner in LA and has to keep it alive while hiding that he's never run anything.",
            engine: "New customers bring new problems every night.",
            notes: "Sample show. Tap New show in My shows when you're ready for your own."
        )
        context.insert(show)
        let people = [
            ("Marcus", "Lead, line cook", "Respect", "Fakes confidence", "Needs Dolores but won't admit it"),
            ("Dolores", "Waitress, 30 years", "The diner to stay the same", "Stubborn", "Tests Marcus constantly"),
            ("Rico", "Rival food truck owner", "The parking lot", "Petty", "Old friend of Marcus"),
        ]
        for (i, p) in people.enumerated() {
            let c = StoryCharacter(name: p.0, role: p.1, want: p.2, flaw: p.3, relationships: p.4,
                                   colorIndex: i, position: Double(i))
            context.insert(c)
            c.show = show
        }
        let pilot = Episode(title: "Pilot", position: 0)
        context.insert(pilot)
        pilot.show = show
        let scenes = [
            ("Marcus gets fired from a fancy restaurant.", "Marcus", "He's out of options", 0),
            ("His uncle leaves him the diner.", "Marcus, Dolores", "He lies that he can run it", 0),
            ("Health inspector shows up at 2am.", "Marcus, Dolores", "He needs Dolores' help", 1),
            ("Rico parks his truck in the diner's lot.", "Marcus, Rico", "", 1),
        ]
        for (i, s) in scenes.enumerated() {
            let scene = StoryScene(text: s.0, who: s.1, change: s.2, act: s.3, position: Double(i))
            context.insert(scene)
            scene.episode = pilot
        }
        try? context.save()
        return show
    }
}
