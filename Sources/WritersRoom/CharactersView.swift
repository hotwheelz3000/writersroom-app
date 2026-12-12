import SwiftData
import SwiftUI

struct CharactersView: View {
    @Environment(\.modelContext) private var context
    @Environment(Router.self) private var router
    @Query(sort: \StoryCharacter.position) private var characters: [StoryCharacter]

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.charactersPath) {
            List {
                Section {
                    TipNote(text: "Give everyone a want and a flaw. Conflict comes from wants that clash.")
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                }
                if characters.isEmpty {
                    EmptyCard(title: "Your cast", message: "Start with your lead and the one person who pushes back.",
                              systemImage: "person.crop.rectangle.stack", actionTitle: "Add character", action: add)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                ForEach(characters) { c in
                    NavigationLink(value: c) {
                        CharacterRow(character: c)
                    }
                    .listRowBackground(Theme.card)
                }
                .onDelete { idx in
                    withAnimation { idx.map { characters[$0] }.forEach(context.delete) }
                }
                .onMove(perform: move)
            }
            .listStyle(.insetGrouped)
            .boardBackground()
            .navigationTitle("Characters")
            .navigationDestination(for: StoryCharacter.self) { CharacterEditor(character: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !characters.isEmpty { EditButton() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: add) { Label("Add character", systemImage: "plus") }
                }
            }
        }
    }

    private func add() {
        let c = StoryCharacter(colorIndex: characters.count % Theme.characterColors.count,
                               position: (characters.last?.position ?? -1) + 1)
        context.insert(c)
        router.charactersPath.append(c)
    }

    private func move(_ from: IndexSet, _ to: Int) {
        var list = characters
        list.move(fromOffsets: from, toOffset: to)
        for (i, c) in list.enumerated() { c.position = Double(i) }
    }
}

private struct CharacterRow: View {
    let character: StoryCharacter

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(Theme.color(for: character.colorIndex).opacity(0.16))
                Text(initials)
                    .font(.system(.subheadline, design: .serif).weight(.bold))
                    .foregroundStyle(Theme.color(for: character.colorIndex))
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text(character.name.isEmpty ? "New character" : character.name)
                    .font(Theme.cardTitle)
                if !character.role.isEmpty {
                    Text(character.role).font(.subheadline).foregroundStyle(Theme.muted)
                }
                let gaps = Core.gaps(character)
                if gaps.isEmpty {
                    Text("Wants \(character.want.lowercasedFirst) · \(character.flaw)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                } else {
                    Text(gaps.joined(separator: " · "))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.accent)
                }
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private var initials: String {
        let parts = character.name.split(separator: " ").prefix(2).compactMap(\.first)
        return parts.isEmpty ? "?" : String(parts).uppercased()
    }
}

struct CharacterEditor: View {
    @Bindable var character: StoryCharacter

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    CardField(label: "Name", text: $character.name, prompt: "Name")
                    CardField(label: "Role", text: $character.role, prompt: "Who they are in the show")
                    CardField(label: "Wants", text: $character.want, prompt: "What they're chasing",
                              multiline: true, script: true)
                    CardField(label: "Flaw", text: $character.flaw, prompt: "What gets in their own way",
                              multiline: true, script: true)
                    CardField(label: "Relationships", text: $character.relationships,
                              prompt: "How they clash or connect with others", multiline: true)
                }
                .indexCard(rule: Theme.color(for: character.colorIndex))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Colour").font(Theme.cardTitle)
                    HStack(spacing: 10) {
                        ForEach(Theme.characterColors.indices, id: \.self) { i in
                            Button {
                                withAnimation(.snappy) { character.colorIndex = i }
                            } label: {
                                Circle()
                                    .fill(Theme.characterColors[i])
                                    .frame(width: 30, height: 30)
                                    .overlay(Circle().strokeBorder(.white, lineWidth: character.colorIndex == i ? 3 : 0))
                                    .overlay(Circle().strokeBorder(Theme.characterColors[i],
                                                                   lineWidth: character.colorIndex == i ? 1 : 0).padding(-3))
                                    .frame(width: 40, height: 44)
                            }
                            .accessibilityLabel("Colour \(i + 1)")
                            .accessibilityAddTraits(character.colorIndex == i ? .isSelected : [])
                        }
                    }
                    Text("Scene cards show this colour wherever the character appears.")
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                .indexCard(rule: Theme.muted)
                TipNote(text: "A strong want is something they can chase on screen. A flaw is what makes them get in their own way.")
            }
            .padding(16)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .boardBackground()
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(character.name.isEmpty ? "New character" : character.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension String {
    var lowercasedFirst: String {
        guard let f = first else { return self }
        return f.lowercased() + dropFirst()
    }
}
