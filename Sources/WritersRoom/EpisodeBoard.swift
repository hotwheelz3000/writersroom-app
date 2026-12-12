import AppCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// One episode as a board: four acts of index-card scenes. Drag a card (long
/// press) onto another card or an act to move it; tap a card to edit it.
struct EpisodeBoard: View {
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    @Bindable var episode: Episode
    private var characters: [StoryCharacter] { episode.show?.sortedCharacters ?? [] }
    @State private var editing: StoryScene?
    @State private var renaming = false
    @State private var newTitle = ""
    @State private var dropTick = 0
    @State private var targetAct: Int?
    @State private var showTips = true

    var body: some View {
        let progress = Core.progress(episode)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22, pinnedViews: []) {
                header(progress)
                ForEach(0..<Core.actCount, id: \.self) { act in
                    actSection(act, count: Int(progress.scenesPerAct.indices.contains(act) ? progress.scenesPerAct[act] : 0))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .boardBackground()
        .navigationTitle(episode.title.isEmpty ? "Untitled" : episode.title)
        .navigationBarTitleDisplayMode(.large)
        .sensoryFeedback(.impact(weight: .light), trigger: dropTick)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        newTitle = episode.title
                        renaming = true
                    } label: { Label("Rename episode", systemImage: "pencil") }
                    Toggle(isOn: $showTips.animation()) { Label("Show tips", systemImage: "lightbulb") }
                    Divider()
                    ShareLink(item: fountain, preview: SharePreview("\(fileName).fountain")) {
                        Label("Export as Fountain script", systemImage: "doc.richtext")
                    }
                    ShareLink(item: plainText) {
                        Label("Share as text", systemImage: "doc.plaintext")
                    }
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
        }
        .alert("Rename episode", isPresented: $renaming) {
            TextField("Title", text: $newTitle)
            Button("Save") { episode.title = newTitle.trimmingCharacters(in: .whitespaces) }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(item: $editing) { scene in
            SceneEditor(scene: scene, characters: characters) { delete(scene) }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear(perform: openPending)
        .onChange(of: router.pendingSceneUID) { _, _ in openPending() }
    }

    // MARK: Header

    private func header(_ p: EpisodeProgress) -> some View {
        HStack(alignment: .center, spacing: 16) {
            ProgressRing(percent: Int(p.percent), size: 64)
            VStack(alignment: .leading, spacing: 8) {
                Text(p.nextStep)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    ForEach(0..<Core.actCount, id: \.self) { act in
                        let n = p.scenesPerAct.indices.contains(act) ? Int(p.scenesPerAct[act]) : 0
                        VStack(spacing: 4) {
                            Capsule()
                                .fill(n == 0 ? Theme.rule : Theme.accent.opacity(min(1, 0.35 + Double(n) * 0.16)))
                                .frame(height: 6)
                            Text("\(n)")
                                .font(.caption2.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(Theme.muted)
                        }
                        .accessibilityElement()
                        .accessibilityLabel("\(Core.actShortName(act)): \(n) scenes")
                    }
                }
            }
        }
        .indexCard(rule: Theme.blue)
    }

    // MARK: Acts

    private func actSection(_ act: Int, count: Int) -> some View {
        let scenes = episode.actScenes(act)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(Core.actShortName(act))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
                    .textCase(.uppercase)
                Text(Core.actTitle(act)).font(Theme.title).foregroundStyle(Theme.ink)
                Spacer()
                Text("\(count)")
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.muted)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Theme.card, in: Capsule())
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            if showTips {
                TipNote(text: Core.actTip(act)).transition(.opacity.combined(with: .move(edge: .top)))
            }
            ForEach(Array(scenes.enumerated()), id: \.element.id) { i, scene in
                SceneCard(number: i + 1, scene: scene, characters: characters)
                    .onTapGesture { editing = scene }
                    .draggable(scene.uid) {
                        SceneCard(number: i + 1, scene: scene, characters: characters)
                            .frame(width: 300)
                    }
                    .dropDestination(for: String.self) { items, _ in
                        guard let uid = items.first else { return false }
                        move(uid, toAct: act, before: scene)
                        return true
                    }
                    .contextMenu { menu(for: scene, act: act, index: i, count: scenes.count) }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Opens the scene. Use actions to move it.")
                    .accessibilityAction(named: "Move up") { shift(scene, by: -1) }
                    .accessibilityAction(named: "Move down") { shift(scene, by: 1) }
            }
            Button {
                addScene(to: act)
            } label: {
                Label(scenes.isEmpty ? "Add the first scene" : "Add scene", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(targetAct == act ? Theme.accent : Theme.blue)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(targetAct == act ? Theme.accent : Theme.blue.opacity(0.35),
                                          style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())
            .dropDestination(for: String.self) { items, _ in
                guard let uid = items.first else { return false }
                move(uid, toAct: act, before: nil)
                return true
            } isTargeted: { on in
                withAnimation(.easeOut(duration: 0.15)) { targetAct = on ? act : (targetAct == act ? nil : targetAct) }
            }
        }
    }

    @ViewBuilder
    private func menu(for scene: StoryScene, act: Int, index: Int, count: Int) -> some View {
        Button { editing = scene } label: { Label("Edit", systemImage: "pencil") }
        if index > 0 {
            Button { shift(scene, by: -1) } label: { Label("Move up", systemImage: "arrow.up") }
        }
        if index < count - 1 {
            Button { shift(scene, by: 1) } label: { Label("Move down", systemImage: "arrow.down") }
        }
        Menu {
            ForEach(0..<Core.actCount, id: \.self) { a in
                if a != act {
                    Button(Core.actName(a)) { move(scene.uid, toAct: a, before: nil) }
                }
            }
        } label: { Label("Move to act", systemImage: "arrow.left.arrow.right") }
        Button { duplicate(scene) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }
        Divider()
        Button(role: .destructive) { delete(scene) } label: { Label("Delete", systemImage: "trash") }
    }

    // MARK: Actions

    private func addScene(to act: Int) {
        let scene = StoryScene(act: act, position: (episode.actScenes(act).last?.position ?? -1) + 1)
        context.insert(scene)
        scene.episode = episode
        editing = scene
    }

    private func move(_ uid: String, toAct act: Int, before target: StoryScene?) {
        guard let scene = episode.scenes.first(where: { $0.uid == uid }), scene !== target else { return }
        withAnimation(.snappy) {
            var list = episode.actScenes(act).filter { $0 !== scene }
            let index = target.flatMap { t in list.firstIndex { $0 === t } } ?? list.count
            list.insert(scene, at: index)
            scene.act = act
            for (i, s) in list.enumerated() { s.position = Double(i) }
        }
        dropTick += 1
    }

    private func shift(_ scene: StoryScene, by delta: Int) {
        var list = episode.actScenes(scene.act)
        guard let i = list.firstIndex(where: { $0 === scene }), list.indices.contains(i + delta) else { return }
        withAnimation(.snappy) {
            list.swapAt(i, i + delta)
            for (n, s) in list.enumerated() { s.position = Double(n) }
        }
        dropTick += 1
    }

    private func duplicate(_ scene: StoryScene) {
        let copy = StoryScene(text: scene.text, who: scene.who, change: scene.change, act: scene.act,
                              position: scene.position + 0.5)
        context.insert(copy)
        copy.episode = episode
    }

    private func delete(_ scene: StoryScene) {
        if editing === scene { editing = nil }
        withAnimation(.snappy) { context.delete(scene) }
    }

    private func openPending() {
        guard let uid = router.pendingSceneUID,
              let scene = episode.scenes.first(where: { $0.uid == uid }) else { return }
        router.pendingSceneUID = nil
        editing = scene
    }

    // MARK: Export

    private var outline: CoreOutline {
        episode.show.map(Core.outline) ?? CoreOutline(show: CoreShow(title: "", logline: "", engine: "", notes: ""),
                                                      characters: [], episodes: [Core.episode(episode)])
    }

    private var fileName: String {
        let base = [episode.show?.title ?? "", episode.title].filter { !$0.isEmpty }.joined(separator: " - ")
        return base.isEmpty ? "Outline" : base
    }

    private var fountain: FountainFile {
        FountainFile(name: fileName, text: exportFountain(outline: outline, episodeId: episode.uid))
    }

    private var plainText: String {
        let o = outline
        return exportText(outline: CoreOutline(show: o.show, characters: o.characters,
                                               episodes: o.episodes.filter { $0.id == episode.uid }))
    }
}

/// A .fountain script file for the share sheet.
struct FountainFile: Transferable, Sendable {
    let name: String
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .plainText) { file in
            Data(file.text.utf8)
        }
        .suggestedFileName { "\($0.name).fountain" }
    }
}

/// An index card for one scene.
struct SceneCard: View {
    let number: Int
    let scene: StoryScene
    let characters: [StoryCharacter]

    var body: some View {
        let people = scene.people
        let color = people.first.flatMap(colorFor) ?? Theme.accent
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(number)")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.muted)
                    .frame(minWidth: 16, alignment: .leading)
                Text(scene.text.isEmpty ? "Empty scene. Tap to write it." : scene.text)
                    .font(Theme.script)
                    .foregroundStyle(scene.text.isEmpty ? Theme.muted : Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !people.isEmpty {
                FlowLayout {
                    ForEach(people, id: \.self) { name in
                        CharacterChip(name: name, color: colorFor(name) ?? Theme.muted)
                    }
                }
                .padding(.leading, 26)
            }
            HStack(spacing: 6) {
                Image(systemName: "arrow.turn.down.right")
                Text(scene.change.isEmpty ? "Add what changes" : scene.change)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.caption.weight(scene.change.isEmpty ? .medium : .regular))
            .foregroundStyle(scene.change.isEmpty ? Theme.accent : Theme.muted)
            .padding(.leading, 26)
        }
        .indexCard(rule: color, padding: 14)
        .contentShape(.dragPreview, RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Scene \(number). \(scene.text). \(scene.who). \(scene.change.isEmpty ? "" : "Changes: \(scene.change)")")
    }

    private func colorFor(_ name: String) -> Color? {
        characters.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }
            .map { Theme.color(for: $0.colorIndex) }
    }
}
