import Testing
@testable import TabletopKit

@Suite struct WaitingOnMeTests {
    let app = RepoRef(owner: "CoachSteff", name: "tabletop")
    let site = RepoRef(owner: "CS-Workx", name: "website")
    let empty = RepoRef(owner: "CoachSteff", name: "notes")

    let appDoc = BacklogDocument(parsing: """
    ## Doing
    ### B-001 In progress  `P1`
    - Waiting on: Steff, this is not Blocked so it does not count.

    ## Open
    ### B-002 Open item  `P2`
    - Waiting on: Steff, neither does this one.

    ## Blocked
    ### B-003 Switch the export to CSV  `P2`
    - Waiting on: Steff, which delimiter does the accountant expect?
    ### B-004 Needs the designer  `P3`
    - Waiting on: Hans, the logo files.
    ### B-005 Shouting name  `P2`
    - Waiting on:    STEFF, pick a colour.
    ### B-006 Someone else  `P3`
    - Waiting on: Steffen, the invoice.
    ### B-007 No question  `P3`
    - Waiting on: Steff

    ## Done
    ### B-008 Finished  `P1`
    - Waiting on: Steff, an old question.
    """)

    let siteDoc = BacklogDocument(parsing: """
    ## Blocked
    ### B-010 Pick the domain  `P1`
    - Added: 2026-12-01
    - Waiting on: steff, .be or .com?
    - Checked: 2026-12-05
    """)

    let emptyDoc = BacklogDocument(parsing: """
    ## Blocked
    ### B-001 Waits on the bank
    - Waiting on: the bank, a signed form.
    """)

    @Test func gathersAcrossReposKeepingRepoIDTitleAndQuestion() {
        let found = WaitingOnMe.gather([(app, appDoc), (empty, emptyDoc), (site, siteDoc)], name: "Steff")
        #expect(found == [
            WaitingQuestion(repo: app, itemID: "B-003", title: "Switch the export to CSV",
                            question: "which delimiter does the accountant expect?"),
            WaitingQuestion(repo: app, itemID: "B-005", title: "Shouting name", question: "pick a colour."),
            WaitingQuestion(repo: app, itemID: "B-007", title: "No question", question: ""),
            WaitingQuestion(repo: site, itemID: "B-010", title: "Pick the domain", question: ".be or .com?"),
        ])
    }

    @Test func ignoresOtherSections() {
        let ids = WaitingOnMe.gather([(app, appDoc)], name: "Steff").map(\.itemID)
        #expect(!ids.contains("B-001") && !ids.contains("B-002") && !ids.contains("B-008"))
    }

    @Test func ignoresOtherNames() {
        let ids = WaitingOnMe.gather([(app, appDoc)], name: "Steff").map(\.itemID)
        #expect(!ids.contains("B-004"))
        #expect(!ids.contains("B-006"))
        #expect(WaitingOnMe.gather([(empty, emptyDoc)], name: "Steff").isEmpty)
    }

    @Test func nothingToGather() {
        #expect(WaitingOnMe.gather([], name: "Steff").isEmpty)
        #expect(WaitingOnMe.gather([(empty, BacklogDocument(parsing: ""))], name: "Steff").isEmpty)
    }

    @Test func matchesTheNameItIsGiven() {
        #expect(WaitingOnMe.gather([(app, appDoc)], name: "Hans").map(\.itemID) == ["B-004"])
        #expect(WaitingOnMe.question(in: "hans: the logo files.", for: "Hans") == "the logo files.")
        #expect(WaitingOnMe.question(in: "Steff, a colour?", for: "Hans") == nil)
        #expect(WaitingOnMe.question(in: "Hansel, a colour?", for: "Hans") == nil)
        #expect(WaitingOnMe.question(in: "Hans, a colour?", for: "  Hans \n") == "a colour?")
    }

    @Test func aBlankNameMatchesNothing() {
        for name in ["", "   "] {
            #expect(WaitingOnMe.gather([(app, appDoc), (site, siteDoc)], name: name).isEmpty)
            for value in ["Steff, a colour?", ", a colour?", "", "  "] {
                #expect(WaitingOnMe.question(in: value, for: name) == nil)
            }
        }
    }
}
