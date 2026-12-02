import Foundation
import Testing
@testable import ContactRankingKit

struct ScoreComponentTests {

    private let ranker = ContactRanker(me: UserProfile(lastName: "Witherspoon"), wordLists: .testing())

    // MARK: - Summaries

    @Test
    func `a boost is shown with a plus and a penalty with a minus`() {
        #expect(ScoreComponent.photo.summary == "Photo +10")
        #expect(ScoreComponent.kinWord.summary == "Kin +50")
        #expect(ScoreComponent.businessSignal.summary == "Business \u{2212}40")
    }

    @Test
    func `every component has a title and points`() {
        for component in ScoreComponent.allCases {
            #expect(!component.title.isEmpty)
            #expect(component.points != 0)
        }
    }

    // MARK: - Breakdown

    @Test
    func `a person at a company with Inc in its name is not penalized`() throws {
        let contact = makeContact(
            first: "Siobhan",
            last: "Plouffe",
            phones: ["5855078322"],
            emails: ["splouffe@apple.com"],
            phoneLabels: ["home"],
            organizationName: "Apple Inc.",
            hasPhoto: true
        )

        let ranked = try #require(ranker.rankedContact(for: contact))

        #expect(ranked.components == [.photo])
        #expect(ranked.score == 10)
    }

    @Test
    func `a trade word in the organization still gets the business penalty`() throws {
        let contact = makeContact(
            first: "Siobhan", last: "Plouffe", phones: ["5855078322"], organizationName: "Apple Plumbing Inc."
        )

        let ranked = try #require(ranker.rankedContact(for: contact))

        #expect(ranked.components == [.businessSignal])
        #expect(ranked.score == -40)
    }

    @Test(arguments: ["Smith LLC", "Inc"])
    func `a company ending in the name itself gets the business penalty`(lastName: String) throws {
        let contact = makeContact(first: "Joe", last: lastName, phones: ["5855078322"])

        let ranked = try #require(ranker.rankedContact(for: contact))

        #expect(ranked.components == [.businessSignal])
    }

    @Test
    func `components list every rule that fired in the order the rules run`() throws {
        let contact = makeContact(
            first: "Mom from gym",
            last: "Witherspoon",
            phones: ["3125550142"],
            phoneLabels: ["_$!<Mobile>!$_"],
            hasPhoto: true,
            birthday: DateComponents(month: 4, day: 12)
        )

        let ranked = try #require(ranker.rankedContact(for: contact))

        #expect(ranked.components == [.kinWord, .photo, .birthday, .mobileNumber, .sameLastName, .contextTag])
        #expect(ranked.isKin)
        #expect(ranked.score == 80)
    }

    @Test
    func `a contact no rule applies to has no components and a score of zero`() throws {
        let contact = makeContact(first: "Sarah", last: "Johnson", phones: ["3125550142"])

        let ranked = try #require(ranker.rankedContact(for: contact))

        #expect(ranked.components.isEmpty)
        #expect(ranked.score == 0)
        #expect(!ranked.isKin)
    }

    // MARK: - Thin names

    @Test(arguments: ["Mom", "Dad", "Papa"])
    func `a kin name with no last name is not a thin name`(name: String) throws {
        let contact = makeContact(first: name, last: "", phones: ["3125550142"])

        let ranked = try #require(ranker.rankedContact(for: contact))

        #expect(ranked.components == [.kinWord])
        #expect(ranked.score == 50)
    }

    @Test
    func `a kin name with no last name ranks with other kin by its score`() {
        let mom = makeContact(id: "mom", first: "Mom", last: "", phones: ["3125550101"])
        let cousin = makeContact(id: "cousin", first: "Cousin Jane", last: "Doe", phones: ["3125550102"])
        let sis = makeContact(
            id: "sis", first: "Sis", last: "", phones: ["3125550103"], phoneLabels: ["_$!<Mobile>!$_"]
        )

        #expect(ranker.rank([cousin, mom, sis]).map(\.id) == ["sis", "cousin", "mom"])
    }

    @Test
    func `a name with no last name that is not kin is still a thin name`() throws {
        let contact = makeContact(first: "Mike", last: "", phones: ["3125550142"])

        #expect(try #require(ranker.rankedContact(for: contact)).components == [.thinName])
    }

    @Test(arguments: ["Brianna Wu", "Garry R. Smith", "Isaiah Araujo \u{1F3CA}"])
    func `a full name typed into the first name field is not a thin name`(name: String) throws {
        let contact = makeContact(first: name, last: "", phones: ["3125550142"])

        #expect(try #require(ranker.rankedContact(for: contact)).components == [])
    }

    @Test(arguments: ["Ashley M", "Mr. Fischer", "Dr. Capozzi", "Mike from gym", "\u{1F3CA}"])
    func `a first name field that does not hold a full name is still a thin name`(name: String) throws {
        let contact = makeContact(first: name, last: "", phones: ["3125550142"])

        #expect(try #require(ranker.rankedContact(for: contact)).components.contains(.thinName))
    }

    @Test(arguments: ["Aunty Judi", "Auntie Sue", "Mammie"])
    func `more family words are kin`(name: String) throws {
        let contact = makeContact(first: name, last: "", phones: ["3125550142"])

        #expect(try #require(ranker.rankedContact(for: contact)).isKin)
    }

    @Test
    func `a related family member with no last name is not a thin name`() throws {
        let ownCard = makeContact(
            first: "Me",
            last: "Myself",
            phones: ["3125550199"],
            relations: [ContactRelation(label: "_$!<Sister>!$_", name: "Jane")]
        )
        let jane = makeContact(first: "Jane", last: "", phones: ["3125550101"])
        let ranker = ContactRanker(me: UserProfile(lastName: "", phoneNumbers: ["3125550199"]), wordLists: .testing())

        let ranked = try #require(ranker.rank([ownCard, jane]).first)

        #expect(ranked.components == [.kinWord])
    }
}
