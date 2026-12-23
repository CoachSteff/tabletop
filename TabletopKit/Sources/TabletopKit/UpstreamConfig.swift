import Foundation

/// The few keys Tabletop needs from a Backlog.md (MrLesk) config. Their file is YAML; this reads top-level keys with a
/// plain or quoted value, inline and block lists, and comments. Anything else in the file is skipped.
struct UpstreamConfig: Equatable, Sendable {
    var projectName: String?
    /// `backlog_directory`, only when it stays inside the repo.
    var directory: String?
    var statuses: [String]?
    var taskPrefix: String?
    /// There is a `projects` key: a workspace over child projects.
    var isWorkspace = false

    /// A root config counts only when it names a project or lists projects.
    var namesProject: Bool { projectName != nil || isWorkspace }

    init(yaml: String) {
        let lines = yaml.replacingOccurrences(of: "\u{FEFF}", with: "").replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        for (i, line) in lines.enumerated() {
            guard let (key, rest) = Self.key(in: line) else { continue }
            let following = lines[(i + 1)...]
            switch key {
            case "project_name": projectName = Self.scalar(rest)
            case "backlog_directory": directory = Self.scalar(rest).flatMap(Self.insideRepo)
            case "task_prefix": taskPrefix = Self.scalar(rest)
            case "statuses":
                let list = Self.list(rest, following: following)
                statuses = list.isEmpty ? nil : list
            case "projects": isWorkspace = true
            default: break
            }
        }
    }

    /// `key: value` at the start of a line. A colon needs a space or the end of the line after it.
    private static func key(in line: String) -> (String, String)? {
        guard let first = line.first, !first.isWhitespace, first != "#", first != "-",
              let match = line.firstMatch(of: /^["']?([A-Za-z_]+)["']?\s*:(\s.*|$)/) else { return nil }
        return (String(match.1), match.2.trimmingCharacters(in: .whitespaces))
    }

    /// The values in a piece of YAML, up to `end`: split at commas for an inline list. Quotes protect commas,
    /// brackets and `#`; a `#` after a space starts a comment.
    private static func values(_ text: String, inList: Bool) -> (values: [String], closed: Bool) {
        var values: [String] = [], current = "", quoted = false
        var quote: Character?
        let chars = Array(text)
        var i = 0
        func trimmed() -> String { quoted ? current : current.trimmingCharacters(in: .whitespaces) }
        func finish() {
            if !trimmed().isEmpty { values.append(trimmed()) }
            current = ""
            quoted = false
        }
        while i < chars.count {
            let c = chars[i]
            if let q = quote {
                if q == "'", c == "'", i + 1 < chars.count, chars[i + 1] == "'" {
                    current.append("'")
                    i += 1
                } else if q == "\"", c == "\\", i + 1 < chars.count {
                    current.append(chars[i + 1])
                    i += 1
                } else if c == q {
                    quote = nil
                } else {
                    current.append(c)
                }
            } else if c == "\"" || c == "'", current.allSatisfy(\.isWhitespace), !quoted {
                current = ""
                quoted = true
                quote = c
            } else if c == "#", i == 0 || chars[i - 1].isWhitespace {
                while i < chars.count, chars[i] != "\n" { i += 1 }
                continue
            } else if inList, c == "," {
                finish()
            } else if inList, c == "]" {
                finish()
                return (values, true)
            } else if !quoted {
                current.append(c == "\n" ? " " : c)
            }
            i += 1
        }
        finish()
        return (values, false)
    }

    private static func scalar(_ text: String) -> String? {
        guard let value = values(text, inList: false).values.first?.trimmingCharacters(in: .whitespaces),
              !value.isEmpty, value != "~", value != "null" else { return nil }
        return value
    }

    private static func list(_ rest: String, following: ArraySlice<String>) -> [String] {
        if rest.hasPrefix("[") {
            let list = values(([String(rest.dropFirst())] + following).joined(separator: "\n"), inList: true)
            return list.closed ? list.values : []
        }
        var items: [String] = []
        for line in following {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            guard line == "-" || line.hasPrefix("- ") else { break }
            if let item = scalar(String(line.dropFirst())) { items.append(item) }
        }
        return items
    }

    /// The configured folder as a path from the root, or nil when it is absolute, leaves the repo or is the root itself.
    static func insideRepo(_ path: String) -> String? {
        let path = path.replacingOccurrences(of: "\\", with: "/")
        guard !path.hasPrefix("/"), path.range(of: "^[A-Za-z]:/", options: .regularExpression) == nil else { return nil }
        var parts: [Substring] = []
        for part in path.split(separator: "/") where part != "." {
            if part != ".." { parts.append(part) } else if parts.popLast() == nil { return nil }
        }
        return parts.isEmpty ? nil : parts.joined(separator: "/")
    }
}

extension UpstreamBoard {
    init(directory: String, configPath: String, config: UpstreamConfig) {
        self.init(directory: directory, configPath: configPath, projectName: config.projectName,
                  statuses: config.statuses ?? Self.defaultStatuses, taskPrefix: config.taskPrefix ?? Self.defaultTaskPrefix,
                  isWorkspace: config.isWorkspace)
    }
}
