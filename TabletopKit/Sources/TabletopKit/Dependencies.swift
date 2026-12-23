import Foundation

/// An item another one depends on, as the item sheet shows it (B-122).
public enum Dependency: Equatable, Sendable {
    case item(id: String, title: String, kind: SectionKind)
    /// Not in one of the six sections of this file. It may have been archived; the archive is not read.
    case missing(id: String)
    /// The item names itself.
    case itself(id: String)

    public var id: String {
        switch self {
        case .item(let id, _, _), .missing(let id), .itself(let id): return id
        }
    }
}

extension BacklogItem {
    static let dependsOnKey = "Depends on"

    /// The IDs in the item's `- Depends on: B-005, B-012` line, each once, in the order of the file.
    public var dependsOn: [String] {
        dependsOnLine.flatMap { Self.parseField(body[$0]) }.flatMap { Self.idList($0.1) } ?? []
    }

    /// The first `Depends on` line that is purely a list of IDs. Any other one is ordinary text.
    var dependsOnLine: Int? {
        body.firstIndex { line in
            guard let (key, value) = Self.parseField(line) else { return false }
            return key == Self.dependsOnKey && Self.idList(value) != nil
        }
    }

    /// Nil when anything but IDs separated by commas is in the text.
    static func idList(_ text: String) -> [String]? {
        var ids: [String] = []
        for part in text.split(separator: ",", omittingEmptySubsequences: false) {
            let id = part.trimmingCharacters(in: .whitespaces)
            guard id.wholeMatch(of: /B-[0-9]+/) != nil else { return nil }
            if !ids.contains(id) { ids.append(id) }
        }
        return ids
    }

    /// Replaces the list, adds it below the item's other lines, or removes it when `ids` is empty.
    /// The same list keeps its line as it is written.
    mutating func setDependsOn(_ ids: [String]) {
        guard ids != dependsOn else { return }
        let line = "- \(Self.dependsOnKey): " + ids.joined(separator: ", ")
        if let index = dependsOnLine {
            if ids.isEmpty { body.remove(at: index) } else { body[index] = line }
        } else {
            body.insert(line, at: BacklogDocument.trimTrailingBlank(body).count)
        }
    }
}

extension BacklogDocument {
    /// What the IDs an item depends on stand for in this file.
    public func dependencies(_ ids: [String], of id: String) -> [Dependency] {
        ids.map { other in
            if other == id { return .itself(id: other) }
            guard let item = item(other), let kind = sectionKind(of: other) else { return .missing(id: other) }
            return .item(id: other, title: item.title, kind: kind)
        }
    }

    /// The edits, with the format upgrade in front when one of them needs it and the file has no version yet.
    public func upgradingIfNeeded(_ ops: [BacklogOp]) -> [BacklogOp] {
        formatVersion == .none && ops.contains(where: \.needsFormatVersion) ? [.upgradeFormat] + ops : ops
    }

    mutating func setDependencies(of id: String, to ids: [String]) throws {
        // An ID that is on the line already may stay, also when its item was archived meanwhile.
        let known = item(id)?.dependsOn ?? []
        if ids.contains(id) { throw BacklogRuleError.dependsOnItself(id) }
        if let missing = ids.first(where: { !known.contains($0) && item($0) == nil }) { throw BacklogRuleError.noSuchItem(missing) }
        var unique: [String] = []
        for other in ids where !unique.contains(other) { unique.append(other) }
        try mutateOpen(id) { $0.setDependsOn(unique) }
    }
}
