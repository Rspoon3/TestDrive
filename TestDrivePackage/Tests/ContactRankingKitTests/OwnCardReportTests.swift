import Testing
@testable import ContactRankingKit

struct OwnCardReportTests {

    private let ranker = ContactRanker(
        me: UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"]), wordLists: .testing()
    )

    private func makeOwnCard(_ relations: [ContactRelation]) -> Contact {
        makeContact(id: "me", first: "Ricky", last: "Witherspoon", phones: ["(312) 555-0199"], relations: relations)
    }

    @Test
    func `no matching card means no own card`() {
        let report = ranker.ownCardReport(in: [makeContact(first: "Sam", last: "Poe", phones: ["3125550101"])])
        #expect(report == .empty)
    }

    @Test
    func `an own card without related names reports none`() {
        let report = ranker.ownCardReport(in: [makeOwnCard([])])

        #expect(report.ownCardCount == 1)
        #expect(report.relations.isEmpty)
    }

    @Test
    func `a related spouse reports its label and the contacts it matches`() {
        let ownCard = makeOwnCard([ContactRelation(label: "_$!<Spouse>!$_", name: "Aimee Witherspoon")])
        let aimee = makeContact(first: "Aimee", last: "Witherspoon", phones: ["3125550101"])

        let report = ranker.ownCardReport(in: [ownCard, aimee])

        #expect(report.ownCardCount == 1)
        #expect(report.relations == [
            OwnCardReport.Relation(id: 0, label: "Spouse", name: "Aimee Witherspoon", isFamilyLabel: true, matchCount: 1),
        ])
    }

    @Test
    func `a short related name that matches no one is reported with zero matches`() {
        let ownCard = makeOwnCard([ContactRelation(label: "wife", name: "Aimee")])
        let aimee = makeContact(first: "Aimee", last: "Witherspoon", phones: ["3125550101"])

        let report = ranker.ownCardReport(in: [ownCard, aimee])

        #expect(report.relations.first?.matchCount == 0)
        #expect(report.relations.first?.isFamilyLabel == true)
    }

    @Test
    func `a label that is not family is reported even though the name matches`() {
        let ownCard = makeOwnCard([ContactRelation(label: "_$!<Friend>!$_", name: "Sam Poe")])
        let sam = makeContact(first: "Sam", last: "Poe", phones: ["3125550101"])

        let relation = ranker.ownCardReport(in: [ownCard, sam]).relations.first

        #expect(relation?.isFamilyLabel == false)
        #expect(relation?.matchCount == 1)
    }

    @Test
    func `the own card itself is not counted as a match`() {
        let ownCard = makeOwnCard([ContactRelation(label: "wife", name: "Ricky Witherspoon")])
        #expect(ranker.ownCardReport(in: [ownCard]).relations.first?.matchCount == 0)
    }

    @Test
    func `labels are made readable`() {
        #expect(ContactRanker.readableLabel("_$!<Spouse>!$_") == "Spouse")
        #expect(ContactRanker.readableLabel("cousin") == "cousin")
        #expect(ContactRanker.readableLabel("_$!<MotherInLaw>!$_") == "Mother In Law")
        #expect(ContactRanker.readableLabel(nil) == "No label")
        #expect(ContactRanker.readableLabel("") == "No label")
    }
}
