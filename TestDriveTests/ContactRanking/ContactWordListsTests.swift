import Foundation
import Testing
@testable import TestDrive

struct ContactWordListsTests {

    @Test
    func `the shipped file has every list filled in`() throws {
        let contents = try ContactWordLists.Contents.load(from: .main)

        #expect(!contents.blocklistWords.isEmpty)
        #expect(!contents.blocklistEmoji.isEmpty)
        #expect(!contents.kinWords.isEmpty)
        #expect(!contents.businessWords.isEmpty)
        #expect(!contents.roleBasedEmailPrefixes.isEmpty)
    }

    @Test
    func `the memorial emoji are the four from the heuristic`() {
        #expect(ContactWordLists.blocklistEmoji == ["\u{1FAA6}", "\u{26B0}", "\u{26B1}", "\u{1F54A}"])
    }

    @Test
    func `the lists match their words`() {
        #expect(ContactWordLists.blocklist.matches(NormalizedText(["Fallen"])))
        #expect(ContactWordLists.kin.matches(NormalizedText(["Mom"])))
        #expect(ContactWordLists.business.matches(NormalizedText(["Joe's Plumbing"])))
        #expect(ContactWordLists.roleBasedEmailPrefixes.contains("noreply"))
    }

    @Test
    func `a bundle without the file fails to load`() {
        #expect(throws: ContactWordLists.Contents.LoadError.missingFile) {
            try ContactWordLists.Contents.load(from: Bundle(for: NSObject.self))
        }
    }

    @Test
    func `a bundle with a malformed file fails to load`() throws {
        let bundle = try makeBundle(containing: "{ \"kinWords\": [\"mom\"] }")

        #expect(throws: ContactWordLists.Contents.LoadError.invalidContents) {
            try ContactWordLists.Contents.load(from: bundle)
        }
    }

    @Test
    func `a bundle with a valid file loads`() throws {
        let json = """
        {
          "blocklistWords": ["rip"],
          "blocklistEmoji": ["x"],
          "kinWords": ["mom"],
          "businessWords": ["plumber"],
          "roleBasedEmailPrefixes": ["info"]
        }
        """
        let contents = try ContactWordLists.Contents.load(from: try makeBundle(containing: json))

        #expect(contents.kinWords == ["mom"])
        #expect(contents.roleBasedEmailPrefixes == ["info"])
    }

    // MARK: - Helpers

    private func makeBundle(containing json: String) throws -> Bundle {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try json.write(to: directory.appendingPathComponent("ContactWordLists.json"), atomically: true, encoding: .utf8)
        return try #require(Bundle(url: directory))
    }
}
