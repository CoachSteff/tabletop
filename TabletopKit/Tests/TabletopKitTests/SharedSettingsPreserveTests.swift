import Foundation
import Testing
@testable import TabletopKit

@Suite struct SharedSettingsPreserveTests {
    // What the backlog skill writes: pretty, sorted keys, slashes unescaped, trailing newline.
    static let withAutopilot = """
    {
      "autopilot" : {
        "enabled" : true,
        "limits" : {
          "maxItems" : 3,
          "ratio" : 0.5
        },
        "notes" : null,
        "repos" : [
          "CoachSteff/tabletop"
        ],
        "workdir" : "~/Developer/tabletop"
      },
      "repos" : [
        "CoachSteff/tabletop"
      ],
      "theme" : "dark"
    }

    """

    @Test func followKeepsEveryOtherKeyAndOnlyReposChanges() throws {
        var settings = try SharedSettings(json: Self.withAutopilot)
        #expect(settings.json == Self.withAutopilot)
        settings.repos.append("CoachSteff/other")
        let before = Self.withAutopilot.split(separator: "\n", omittingEmptySubsequences: false)
        let after = settings.json.split(separator: "\n", omittingEmptySubsequences: false)
        // Only the two lines of the new repo differ: a changed comma and an added line.
        #expect(after.count == before.count + 1)
        let changed = after.filter { !before.contains($0) }
        #expect(changed == ["    \"CoachSteff/tabletop\",", "    \"CoachSteff/other\""])
        #expect(settings.json.contains("\"maxItems\" : 3"))
        #expect(settings.json.contains("\"ratio\" : 0.5"))
        #expect(settings.json.contains("\"workdir\" : \"~/Developer/tabletop\""))
    }

    @Test func unfollowKeepsAutopilotJSONEqual() throws {
        var settings = try SharedSettings(json: Self.withAutopilot)
        settings.repos = []
        let old = try JSONSerialization.jsonObject(with: Data(Self.withAutopilot.utf8)) as! [String: Any]
        var new = try JSONSerialization.jsonObject(with: Data(settings.json.utf8)) as! [String: Any]
        #expect(new["repos"] as? [String] == [])
        new["repos"] = old["repos"]
        #expect(NSDictionary(dictionary: new) == NSDictionary(dictionary: old))
    }

    @Test func slashesStayUnescaped() throws {
        let settings = try SharedSettings(json: #"{"repos":[],"path":"a/b"}"#)
        #expect(settings.json.contains("\"a/b\""))
    }

    @Test func missingFileGivesJustRepos() {
        #expect(SharedSettings(repos: ["a/b"]).json == "{\n  \"repos\" : [\n    \"a/b\"\n  ]\n}\n")
    }

    @Test func fileWithoutReposIsKept() throws {
        var settings = try SharedSettings(json: #"{"autopilot":{"on":true}}"#)
        #expect(settings.repos == [])
        settings.repos = ["a/b"]
        #expect(settings.json.contains("\"autopilot\""))
    }

    @Test func unreadableFilesThrow() {
        for text in ["", "not json", "{\"repos\": [", "[]", "\"x\"", "42"] {
            #expect(throws: SharedSettingsError.unreadable) { try SharedSettings(json: text) }
        }
    }

    @Test func badReposThrow() {
        for text in [#"{"repos":"a/b"}"#, #"{"repos":["a/b",3]}"#, #"{"repos":{"a":1}}"#, #"{"repos":null}"#] {
            #expect(throws: SharedSettingsError.badRepos) { try SharedSettings(json: text) }
        }
    }
}
