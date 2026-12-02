import Foundation
import Testing
@testable import ContactRankingKit

/// One test per row of the heuristic's test-case table.
struct ContactRankerHeuristicTests {

    private let ranker = ContactRanker(
        me: UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"], emailAddresses: ["me@example.com"]),
        wordLists: .testing()
    )

    /// Mid-ranked filler, so "top" and "last" mean something.
    private var filler: [Contact] {
        [
            makeContact(id: "filler1", first: "Alex", last: "Rivera", phones: ["3125550151"]),
            makeContact(id: "filler2", first: "Jordan", last: "Kim", phones: ["3125550152"]),
        ]
    }

    @Test
    func `Mom with a mobile number is on top`() {
        let mom = makeContact(
            id: "mom", first: "Mom", last: "", phones: ["3125550101"], phoneLabels: ["_$!<Mobile>!$_"]
        )
        #expect(ranker.rank(filler + [mom]).first?.id == "mom")
    }

    @Test(arguments: ["Mom \u{1F54A}\u{FE0F}", "Dad RIP", "In loving memory Grandma"])
    func `memorial names are excluded`(name: String) {
        let contact = makeContact(first: name, last: "", phones: ["3125550101"])
        #expect(ranker.exclusionReason(for: contact) == .memorialOrNegativeLabel)
        #expect(ranker.rank([contact]).isEmpty)
    }

    @Test(arguments: ["Ex Jake", "Blocked"])
    func `negative names are excluded`(name: String) {
        let contact = makeContact(first: name, last: "", phones: ["3125550101"])
        #expect(ranker.exclusionReason(for: contact) == .memorialOrNegativeLabel)
        #expect(ranker.rank([contact]).isEmpty)
    }

    @Test
    func `only a toll-free number and no email is excluded`() {
        let contact = makeContact(first: "Help", last: "Line", phones: ["+1-800-555-0100"])
        #expect(ranker.exclusionReason(for: contact) == .onlyUnusableNumbers)
    }

    @Test
    func `a toll-free number plus a mobile number is kept`() {
        let contact = makeContact(
            first: "Pat",
            last: "Doe",
            phones: ["+1-800-555-0100", "3125550102"],
            phoneLabels: ["_$!<Work>!$_", "_$!<Mobile>!$_"]
        )
        #expect(ranker.rankedContact(for: contact) != nil)
    }

    @Test
    func `an organization card is excluded`() {
        let contact = makeContact(
            first: "Joe's Plumbing", last: "", phones: ["3125550103"], organizationName: "Joe's Plumbing",
            isOrganization: true
        )
        #expect(ranker.exclusionReason(for: contact) == .businessCard)
    }

    @Test
    func `a person card named like a business is last`() {
        let plumbing = makeContact(id: "plumbing", first: "Joe's", last: "Plumbing", phones: ["3125550103"])
        #expect(ranker.rank(filler + [plumbing]).last?.id == "plumbing")
    }

    @Test
    func `an info email on a person card is last`() {
        let info = makeContact(id: "info", first: "Dana", last: "Brown", emails: ["info@salon.com"])
        #expect(ranker.rank(filler + [info]).last?.id == "info")
    }

    @Test
    func `Sarah Johnson with a photo birthday and mobile number is high`() {
        let sarah = makeContact(
            id: "sarah",
            first: "Sarah",
            last: "Johnson",
            phones: ["3125550106"],
            phoneLabels: ["_$!<Mobile>!$_"],
            hasPhoto: true,
            birthday: DateComponents(month: 4, day: 12)
        )
        #expect(ranker.rank(filler + [sarah]).first?.id == "sarah")
    }

    @Test
    func `Mike with only a phone is middle-low`() {
        let mike = makeContact(id: "mike", first: "Mike", last: "", phones: ["3125550107"])
        let sarah = makeContact(id: "sarah", first: "Sarah", last: "Johnson", phones: ["3125550106"], hasPhoto: true)
        let plumbing = makeContact(id: "plumbing", first: "Joe", last: "Plumber", phones: ["3125550103"])

        let ids = ranker.rank([plumbing, mike, sarah]).map(\.id)
        #expect(ids == ["sarah", "mike", "plumbing"])
    }

    @Test
    func `Mike from gym ranks lower than Mike`() {
        let mike = makeContact(id: "mike", first: "Mike", last: "", phones: ["3125550107"])
        let mikeFromGym = makeContact(id: "gym", first: "Mike from gym", last: "", phones: ["3125550108"])

        let ids = ranker.rank([mikeFromGym, mike]).map(\.id)
        #expect(ids == ["mike", "gym"])
    }

    @Test
    func `the own card is excluded`() {
        let contact = makeContact(first: "Ricky", last: "Witherspoon", phones: ["(312) 555-0199"])
        #expect(ranker.exclusionReason(for: contact) == .ownCard)
        #expect(ranker.rank([contact]).isEmpty)
    }
}
