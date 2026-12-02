import Foundation
import Testing
@testable import ContactRankingKit

struct FixtureTests {

    /// Every JSON file in the package's `Fixtures` folder.
    private static var fixtureURLs: [URL] {
        let folder = URL(filePath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Fixtures")

        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.sorted { $0.path < $1.path }
    }

    @Test
    func `there are fixtures to check`() {
        #expect(Self.fixtureURLs.count >= 2)
    }

    @Test(arguments: fixtureURLs)
    func `every expectation in the fixture holds`(url: URL) throws {
        let fixture = try ContactFixture.load(from: url)
        let failures = FixtureChecker(ranker: try fixture.makeRanker()).failures(in: fixture)

        #expect(failures.isEmpty, "\(url.lastPathComponent): \(failures)")
    }

    @Test
    func `a failing expectation is reported`() throws {
        let json = """
        { "contacts": [
          { "id": "a", "firstName": "Mike", "phones": [{ "number": "3125550142" }],
            "expect": { "kin": true, "score": 99, "components": ["photo"], "excluded": "ownCard", "outranks": ["b"] } },
          { "id": "b", "firstName": "Mom", "phones": [{ "number": "3125550143" }],
            "expect": { "excluded": "ownCard" } },
          { "id": "c", "firstName": "Sam", "phones": [{ "number": "3125550144" }],
            "expect": { "excluded": null } },
          { "id": "d", "firstName": "Pat", "lastName": "Lee",
            "expect": { "excluded": "ownCard" } },
          { "id": "e", "firstName": "Dad RIP", "phones": [{ "number": "3125550145" }],
            "expect": { "excluded": "ownCard" } },
          { "id": "f", "firstName": "Sue", "phones": [{ "number": "3125550146" }],
            "expect": { "outranks": ["missing"] } }
        ] }
        """
        let fixture = try JSONDecoder().decode(ContactFixture.self, from: Data(json.utf8))

        let failures = FixtureChecker(ranker: try fixture.makeRanker()).failures(in: fixture)
        let messages = failures.map { "\($0.contactID): \($0.message)" }

        #expect(messages.contains("a: ranked, expected it to be excluded as ownCard"))
        #expect(messages.contains("b: ranked, expected it to be excluded as ownCard"))
        #expect(messages.contains("d: excluded as noWayToReach, expected ownCard"))
        #expect(messages.contains("e: excluded as memorialOrNegativeLabel, expected ownCard"))
        #expect(!failures.contains { $0.contactID == "c" })
        #expect(!failures.contains { $0.contactID == "f" })
    }

    @Test
    func `an excluded contact that was expected to rank is reported`() throws {
        let json = """
        { "contacts": [{ "id": "a", "firstName": "Mike", "expect": { "excluded": null } }] }
        """
        let fixture = try JSONDecoder().decode(ContactFixture.self, from: Data(json.utf8))

        let failures = FixtureChecker(ranker: try fixture.makeRanker()).failures(in: fixture)

        #expect(failures.map(\.message) == ["excluded as noWayToReach, expected it to be ranked"])
    }

    @Test
    func `score kin and component mismatches are reported`() throws {
        let json = """
        { "contacts": [{ "id": "a", "firstName": "Mike", "phones": [{ "number": "3125550142" }],
          "expect": { "kin": true, "score": 99, "components": ["photo"], "outranks": ["zzz"] } }] }
        """
        let fixture = try JSONDecoder().decode(ContactFixture.self, from: Data(json.utf8))

        let messages = FixtureChecker(ranker: try fixture.makeRanker()).failures(in: fixture).map(\.message)

        #expect(messages == [
            "kin is false, expected true",
            "score is -10, expected 99",
            "components are [\"thinName\"], expected [\"photo\"]",
        ])
    }

    @Test
    func `a contact that does not outrank another is reported`() throws {
        let json = """
        { "contacts": [
          { "id": "low", "firstName": "Mike", "phones": [{ "number": "3125550142" }], "expect": { "outranks": ["high"] } },
          { "id": "high", "firstName": "Sarah", "lastName": "Lee", "hasPhoto": true, "phones": [{ "number": "3125550143" }] }
        ] }
        """
        let fixture = try JSONDecoder().decode(ContactFixture.self, from: Data(json.utf8))

        let messages = FixtureChecker(ranker: try fixture.makeRanker()).failures(in: fixture).map(\.message)

        #expect(messages == ["does not outrank high"])
    }
}
