import SwiftUI

/// Sheet for writing one scene: what happens, who's in it, what changes, which act.
struct SceneEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var scene: StoryScene
    let characters: [StoryCharacter]
    let onDelete: () -> Void
    @State private var confirmDelete = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("What happens").font(Theme.label).foregroundStyle(Theme.muted)
                        TextField("One line about the scene", text: $scene.text, axis: .vertical)
                            .font(Theme.script)
                            .lineLimit(2...8)
                            .focused($focused)
                            .padding(12)
                            .background(Theme.board, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .accessibilityLabel("What happens")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Who's in it").font(Theme.label).foregroundStyle(Theme.muted)
                        if characters.isEmpty {
                            Text("Add characters on the Characters tab to pick them here.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            FlowLayout(spacing: 8) {
                                ForEach(characters) { c in
                                    let on = isIn(c.name)
                                    Button {
                                        toggle(c.name)
                                    } label: {
                                        CharacterChip(name: c.name.isEmpty ? "Unnamed" : c.name,
                                                      color: Theme.color(for: c.colorIndex), selected: on)
                                            .frame(minHeight: 36)
                                    }
                                    .buttonStyle(PressableStyle())
                                    .disabled(c.name.isEmpty)
                                    .accessibilityAddTraits(on ? .isSelected : [])
                                }
                            }
                        }
                        TextField("Or type names, separated by commas", text: $scene.who)
                            .font(.subheadline)
                            .padding(10)
                            .background(Theme.board, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .accessibilityLabel("Who's in it")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("What changes").font(Theme.label).foregroundStyle(Theme.muted)
                        TextField("Every scene should change something", text: $scene.change, axis: .vertical)
                            .font(Theme.script)
                            .lineLimit(1...4)
                            .padding(12)
                            .background(Theme.board, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .accessibilityLabel("What changes")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Act").font(Theme.label).foregroundStyle(Theme.muted)
                        Picker("Act", selection: actBinding) {
                            ForEach(0..<Core.actCount, id: \.self) { Text("\($0 + 1)").tag($0) }
                        }
                        .pickerStyle(.segmented)
                        Text(Core.actTip(scene.act))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Label("Delete scene", systemImage: "trash").frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 6)
                }
                .padding(20)
            }
            .background(Theme.card.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(Core.actName(scene.act))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.fontWeight(.semibold)
                }
            }
            .confirmationDialog("Delete this scene?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    dismiss()
                    onDelete()
                }
            }
            .onAppear { if scene.text.isEmpty { focused = true } }
        }
    }

    /// Changing the act puts the scene at the end of its new act.
    private var actBinding: Binding<Int> {
        Binding(get: { scene.act }, set: { new in
            guard new != scene.act else { return }
            let last = scene.episode?.actScenes(new).last?.position ?? -1
            withAnimation(.snappy) {
                scene.act = new
                scene.position = last + 1
            }
        })
    }

    private func isIn(_ name: String) -> Bool {
        scene.people.contains { $0.caseInsensitiveCompare(name) == .orderedSame }
    }

    private func toggle(_ name: String) {
        var list = scene.people
        if let i = list.firstIndex(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
            list.remove(at: i)
        } else {
            list.append(name)
        }
        scene.who = list.joined(separator: ", ")
    }
}
