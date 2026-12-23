import Testing
@testable import TabletopKit

@Suite struct OwnerNameTests {
    private func mac(saved: String? = nil, existing: Bool = false, accountName: String) -> String {
        OwnerName.starting(saved: saved, onMac: true, hasRepos: existing, hasToken: existing, accountName: accountName)
    }

    private func phone(saved: String? = nil, hasRepos: Bool = false, hasToken: Bool = false) -> String {
        OwnerName.starting(saved: saved, onMac: false, hasRepos: hasRepos, hasToken: hasToken, accountName: "")
    }

    @Test func theMacTakesTheFirstWordOfTheAccountNameAlsoOnAnExistingInstall() {
        #expect(mac(existing: true, accountName: "Hans Peeters") == "Hans")
        #expect(mac(accountName: "  Hans  ") == "Hans")
    }

    @Test func anEmptyMacAccountNameGivesEmpty() {
        #expect(mac(existing: true, accountName: "") == "")
        #expect(mac(accountName: "   ") == "")
    }

    @Test func anExistingIPhoneOrIPadInstallKeepsTheOldName() {
        #expect(phone(hasRepos: true) == "Steff")
        #expect(phone(hasToken: true) == "Steff")
    }

    @Test func aFreshIPhoneOrIPadInstallStartsEmpty() {
        #expect(phone() == "")
    }

    @Test func aSavedNameAlwaysWins() {
        #expect(mac(saved: "Ada", existing: true, accountName: "Hans Peeters") == "Ada")
        #expect(phone(saved: "Ada", hasRepos: true, hasToken: true) == "Ada")
        // Emptied, or saved empty by a fresh install that has connected since.
        #expect(phone(saved: "", hasRepos: true, hasToken: true) == "")
        #expect(mac(saved: "", accountName: "Hans Peeters") == "")
    }

    @Test func theSourceNamesTheUser() {
        #expect(OwnerName.source(" Hans ") == "Hans (Tabletop)")
        #expect(OwnerName.source("  ") == "Tabletop")
    }
}
