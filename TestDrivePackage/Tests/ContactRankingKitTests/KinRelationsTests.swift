import Contacts
import Testing
@testable import ContactRankingKit

struct KinRelationsTests {

    private let sister = CNLabelContactRelationSister
    private let friend = CNLabelContactRelationFriend

    // MARK: - Matching

    @Test
    func `an empty set matches no one`() {
        #expect(!KinRelations().matches(makeContact(first: "Jane", last: "Smith")))
    }

    @Test
    func `a full related name matches that contact and allows for middle names`() {
        let kin = makeKinRelations([(sister, "Jane Smith")])

        #expect(kin.matches(makeContact(first: "Jane", last: "Smith")))
        #expect(kin.matches(makeContact(first: "Jane Q", last: "Smith")))
        #expect(!kin.matches(makeContact(first: "Jane", last: "Jones")))
    }

    @Test
    func `a title in the related name does not stop the match`() {
        let kin = makeKinRelations([(sister, "Mr. Brian Rondeau")])

        #expect(kin.matches(makeContact(first: "Brian", last: "Rondeau")))
        #expect(!kin.matches(makeContact(first: "Brian", last: "Smith")))
        #expect(!kin.matches(makeContact(first: "Brian", last: "")))
    }

    @Test
    func `a single related name matches only a contact with exactly that name`() {
        let kin = makeKinRelations([(sister, "Jane")])

        #expect(kin.matches(makeContact(first: "Jane", last: "")))
        #expect(kin.matches(makeContact(first: "Pat", last: "Lee", nickname: "Jane")))
        #expect(!kin.matches(makeContact(first: "Jane", last: "Smith")))
    }

    @Test
    func `matching ignores case and accents`() {
        let kin = makeKinRelations([(sister, "JOS\u{C9} Garc\u{ED}a")])
        #expect(kin.matches(makeContact(first: "Jose", last: "Garcia")))
    }

    @Test
    func `only family labels count`() {
        let kin = makeKinRelations([(friend, "Jane Smith"), (nil, "Pat Lee"), ("coworker", "Sam Poe")])

        #expect(!kin.matches(makeContact(first: "Jane", last: "Smith")))
        #expect(!kin.matches(makeContact(first: "Pat", last: "Lee")))
        #expect(!kin.matches(makeContact(first: "Sam", last: "Poe")))
    }

    @Test(arguments: ["_$!<MotherInLaw>!$_", "_$!<FatherInLaw>!$_", "_$!<SisterInLaw>!$_", "_$!<BrotherInLaw>!$_", "_$!<GrandmotherFathersMother>!$_"])
    func `the compound system labels count as family`(label: String) {
        let kin = makeKinRelations([(label, "Sandra Rondeau")])
        #expect(kin.matches(makeContact(first: "Sandra", last: "Rondeau")))
    }

    @Test
    func `a custom family label counts`() {
        let kin = makeKinRelations([("cousin", "Sam Poe")])
        #expect(kin.matches(makeContact(first: "Sam", last: "Poe")))
    }

    @Test
    func `a blank related name matches no one`() {
        let kin = makeKinRelations([(sister, "  ")])
        #expect(!kin.matches(makeContact(first: "", last: "")))
    }

    // MARK: - Ranking

    private let me = UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"])

    private var ranker: ContactRanker {
        ContactRanker(me: me, wordLists: .testing())
    }

    @Test
    func `a related sister on the own card is first and the own card is hidden`() {
        let ownCard = makeContact(
            id: "me",
            first: "Ricky",
            last: "Witherspoon",
            phones: ["(312) 555-0199"],
            relations: [ContactRelation(label: sister, name: "Jane Smith")]
        )
        let jane = makeContact(id: "jane", first: "Jane", last: "Smith", phones: ["3125550101"])
        let sarah = makeContact(id: "sarah", first: "Sarah", last: "Johnson", phones: ["3125550102"], hasPhoto: true)

        let ranked = ranker.rank([sarah, ownCard, jane])

        #expect(ranked.map(\.id) == ["jane", "sarah"])
        #expect(ranked.first?.isKin == true)
        #expect(ranked.first?.score == 50)
    }

    @Test
    func `relations on a card that is not the users own are ignored`() {
        let otherCard = makeContact(
            id: "other",
            first: "Pat",
            last: "Lee",
            phones: ["3125550103"],
            relations: [ContactRelation(label: sister, name: "Jane Smith")]
        )
        let jane = makeContact(id: "jane", first: "Jane", last: "Smith", phones: ["3125550101"])

        let ranked = ranker.rank([otherCard, jane])

        #expect(ranked.allSatisfy { !$0.isKin })
    }

    @Test
    func `a related contact that is excluded stays excluded`() {
        let ownCard = makeContact(
            first: "Ricky",
            last: "Witherspoon",
            phones: ["3125550199"],
            relations: [ContactRelation(label: sister, name: "Jane Smith")]
        )
        let noWayToReach = makeContact(id: "jane", first: "Jane", last: "Smith")

        #expect(ranker.rank([ownCard, noWayToReach]).isEmpty)
    }

    @Test
    func `a single contact can be scored against given relations`() {
        let jane = makeContact(first: "Jane", last: "Smith", phones: ["3125550101"])
        let kin = makeKinRelations([(sister, "Jane Smith")])

        #expect(ranker.rankedContact(for: jane)?.isKin == false)
        #expect(ranker.rankedContact(for: jane, kinRelations: kin)?.isKin == true)
    }

    // MARK: - Helpers

    private func makeKinRelations(_ relations: [(label: String?, name: String)]) -> KinRelations {
        let ownCard = makeContact(
            first: "Me",
            last: "Myself",
            relations: relations.map { ContactRelation(label: $0.label, name: $0.name) }
        )
        return KinRelations(ownCards: [ownCard], wordLists: .testing())
    }
}
