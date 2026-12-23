import SwiftUI
import TabletopKit

/// The items an item depends on (B-122). One that is in this backlog opens; one that is not says so.
struct DependsOnSection: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let doc: BacklogDocument
    let itemID: String
    @Binding var ids: [String]
    /// Only where the new BACKLOG.md format may be written; otherwise the list is there to read and follow.
    let editable: Bool
    let open: (String) -> Void

    var body: some View {
        let dependencies = doc.dependencies(ids, of: itemID)
        if editable || !dependencies.isEmpty {
            Section {
                ForEach(dependencies, id: \.id) { d in
                    HStack(spacing: 12) {
                        row(d)
                        if editable {
                            Button { ids.removeAll { $0 == d.id } } label: {
                                Image(systemName: "minus.circle").foregroundStyle(.red)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Remove \(d.id)")
                        }
                    }
                }
                if editable { addMenu }
            } header: {
                Text("Depends on")
            } footer: {
                if dependencies.contains(where: { if case .missing = $0 { true } else { false } }) {
                    Text("An item that is not in this backlog may have been archived.")
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ d: Dependency) -> some View {
        switch d {
        case let .item(id, title, kind):
            Button { open(id) } label: {
                line {
                    Text(verbatim: id).font(.callout.monospaced()).foregroundStyle(.tint)
                    Text(verbatim: title).foregroundStyle(.tint)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    // The colour, not the style: within a button that is a paler tint.
                    Text(verbatim: kind.rawValue).font(.callout).foregroundStyle(Color.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(Text(verbatim: "\(id) \(title), \(kind.rawValue)"))
            .accessibilityAddTraits(.isLink)
        case .missing(let id): plain(id, Text("Not in this backlog"))
        case .itself(let id): plain(id, Text("This item itself"))
        }
    }

    private func plain(_ id: String, _ note: Text) -> some View {
        line {
            Text(verbatim: id).font(.callout.monospaced())
            (Text(Image(systemName: "questionmark.circle")) + Text(verbatim: " ") + note).font(.callout)
                .frame(maxWidth: .infinity, alignment: typeSize.isAccessibilitySize ? .leading : .trailing)
        }
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(id), ") + note)
        .accessibilityAddTraits(.isStaticText)
    }

    /// Side by side, or below each other at the text sizes where a title would get no room.
    private func line(@ViewBuilder _ content: () -> some View) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                                                  : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout(content)
    }

    /// Items that are still to do: a closed one no longer holds anything up.
    private var addMenu: some View {
        Menu {
            ForEach(SectionKind.allCases.filter { !$0.isClosed }, id: \.self) { kind in
                let items = doc.items(in: kind).filter { $0.id != itemID && !ids.contains($0.id) }
                if !items.isEmpty {
                    Section(kind.rawValue) {
                        ForEach(items) { item in
                            Button { ids.append(item.id) } label: { Text(verbatim: "\(item.id) \(item.title)") }
                        }
                    }
                }
            }
        } label: {
            Label("Add a dependency", systemImage: "plus")
        }
    }
}
