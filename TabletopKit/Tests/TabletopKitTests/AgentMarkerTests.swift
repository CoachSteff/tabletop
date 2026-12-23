import Testing
@testable import TabletopKit

@Suite struct AgentMarkerTests {
    private func item(_ lines: String...) -> BacklogItem {
        BacklogItem(id: "B-001", title: "Item", priority: .p2, body: lines)
    }

    private func marker(source: String, name: String = "Steff") -> AgentMarker? {
        item("- Added: 2026-12-21 · source: \(source)", "- Done when: it works.").agentMarker(name: name)
    }

    /// Every source form in tabletop's BACKLOG.md at 7d930e1 that an agent wrote.
    @Test(arguments: [
        "Claude (session 2026-12-06)",
        "Mac UI code review (session 261221-ready-beaver)",
        "Mac UI review (session 261221-ready-beaver)",
        "SOP review, session 261206-witty-carbon",
        "session 261215-rapid-gold (App Store preparation)",
        "sprint 261206-strong-quasar (workers B-020, B-010)",
        "sprint 261207-strong-aurora (B-029 review)",
        "sprint 261211-fleet-badger (CS-Workx skills repo, B-003 review)",
        "sprint 261221-fine-carbon (B-030 review)",
        "sprint 261221-vast-clover (B-057 review)",
        "worker 261206-tall-stone, sprint 261206-wild-dusk",
    ])
    func agentSources(_ source: String) {
        #expect(marker(source: source) == .byAgent)
    }

    /// Every source form there that is Steff's, or names no agent.
    @Test(arguments: [
        "SPEC.md, UI section",
        "Steff (Tabletop)",
        "Steff (Tabletop), as \"add settings option for the UI to be more or less spatious (compact, normal, spatious)\"",
        "Steff (session 2026-12-06)",
        "Steff (session 261206-onyx-thistle)",
        "Steff (session 261221-ready-beaver)",
        "Steff (sprint 261206-wild-dusk review)",
        "Steff and Mac UI review (session 261221-ready-beaver)",
        "Steff and first-launch review (session 261221-ready-beaver)",
        "Steff and provider review (session 261221-ready-beaver)",
        "Steff, autopilot design (session 261211-snug-meadow)",
        "Steff, release readiness (session 261215-rapid-gold)",
        "Steff, self-hosted providers (session 261221-ready-beaver)",
        "first build",
        "steff (session 261221-ready-beaver)",
    ])
    func steffSources(_ source: String) {
        #expect(marker(source: source) == nil)
    }

    @Test func steffenIsNotSteff() {
        #expect(marker(source: "Steffen (session 261221-ready-beaver)") == .byAgent)
    }

    @Test func anotherName() {
        #expect(marker(source: "Hans, session x", name: "Hans") == nil)
        #expect(marker(source: "hans (sprint 1)", name: "Hans") == nil)
        #expect(marker(source: "steff, session x", name: "Hans") == .byAgent)
        #expect(marker(source: "Hansel, session x", name: "Hans") == .byAgent)
        #expect(item("- Source: Hans, session x").agentMarker(name: "Hans") == nil)
    }

    @Test(arguments: ["", "  "])
    func blankNameMatchesNoSource(_ name: String) {
        #expect(marker(source: "Steff (session 1)", name: name) == .byAgent)
        #expect(marker(source: "Steff (Tabletop)", name: name) == nil)
        #expect(marker(source: "first build", name: name) == nil)
    }

    @Test func noSourceOrNoAddedLine() {
        #expect(item("- Added: 2026-12-21", "- Done when: x").agentMarker(name: "Steff") == nil)
        #expect(item("- Done when: a session ends cleanly").agentMarker(name: "Steff") == nil)
    }

    @Test func separateSourceLine() {
        #expect(item("- Source: sprint 261221-fine-carbon").agentMarker(name: "Steff") == .byAgent)
    }

    @Test func unconfirmedPromotion() {
        let i = item("- Added: 2026-12-21 · source: Steff (Tabletop)", "- Promoted: 2026-12-21 · by: 261221-ready-beaver")
        #expect(i.agentMarker(name: "Steff") == .awaitingConfirmation)
    }

    @Test func confirmedPromotion() {
        let i = item("- Added: 2026-12-21 · source: Steff (Tabletop)",
                     "- Promoted: 2026-12-11 · by: groom · confirmed: 2026-12-12")
        #expect(i.agentMarker(name: "Steff") == .byAgent)
    }

    @Test func confirmedInSession() {
        let i = item("- Promoted: 2026-12-21 · by: sprint · confirmed: 2026-12-21 (Steff, in session)")
        #expect(i.agentMarker(name: "Steff") == .byAgent)
    }

    @Test func closedItemsNoLongerAwait() {
        let i = item("- Promoted: 2026-12-21 · by: 261221-ready-beaver")
        #expect(i.agentMarker(in: .ready, name: "Steff") == .awaitingConfirmation)
        #expect(i.agentMarker(in: .doing, name: "Steff") == .awaitingConfirmation)
        #expect(i.agentMarker(in: .done, name: "Steff") == .byAgent)
        #expect(i.agentMarker(in: .dropped, name: "Steff") == .byAgent)
        #expect(item("- Added: x · source: Steff").agentMarker(in: .done, name: "Steff") == nil)
    }

    /// Deleting the line confirms, so a Steff item without one shows nothing.
    @Test func deletedPromotionLine() {
        #expect(marker(source: "Steff, autopilot design (session 261211-snug-meadow)") == nil)
    }

    /// The real file: the seven promoted items await confirmation, the agent-sourced ones are marked.
    @Test func realBacklogShape() {
        let doc = BacklogDocument(parsing: """
        ## Ready
        ### B-056 Connect SourceHut  `P2`
        - Added: 2026-12-21 · source: Steff, self-hosted providers (session 261221-ready-beaver)
        - Promoted: 2026-12-21 · by: 261221-ready-beaver
        ### B-059 Keep the save status clear  `P2`
        - Added: 2026-12-21 · source: sprint 261221-vast-clover (B-057 review)
        ### B-060 Steff's own  `P3`
        - Added: 2026-12-21 · source: Steff (Tabletop)
        """)
        #expect(doc.items(in: .ready).map { $0.agentMarker(name: "Steff") } == [.awaitingConfirmation, .byAgent, nil])
    }
}
