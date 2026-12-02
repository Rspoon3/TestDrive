import Foundation
import Testing
@testable import ContactRankingKit

struct ContactWordListsTests {

    // MARK: - Shipped file

    @Test
    func `the shipped file has every list filled in`() throws {
        let contents = try ContactWordLists.Contents.load(from: .module)

        #expect(!contents.blocklistWords.isEmpty)
        #expect(!contents.blocklistEmoji.isEmpty)
        #expect(contents.kinWords["en"]?.isEmpty == false)
        #expect(contents.kinWords["es"]?.isEmpty == false)
        #expect(contents.kinRelationLabels["en"]?.isEmpty == false)
        #expect(contents.businessWords["en"]?.isEmpty == false)
        #expect(contents.legalSuffixes["en"]?.isEmpty == false)
        #expect(!contents.roleBasedEmailPrefixes.isEmpty)
    }

    @Test
    func `the memorial emoji are the four from the heuristic`() {
        #expect(ContactWordLists.testing().blocklistEmoji == ["\u{1FAA6}", "\u{26B0}", "\u{26B1}", "\u{1F54A}"])
    }

    @Test
    func `the English lists match their words`() {
        let lists = ContactWordLists.testing()

        #expect(lists.blocklist.matches(NormalizedText(["Fallen"])))
        #expect(lists.kin.matches(NormalizedText(["Mom"])))
        #expect(lists.business.matches(NormalizedText(["Joe's Plumbing"])))
        #expect(lists.legalSuffixes.matches(NormalizedText(["Smith LLC"])))
        #expect(!lists.business.matches(NormalizedText(["Apple Inc."])))
        #expect(lists.roleBasedEmailPrefixes.contains("noreply"))
    }

    @Test
    func `the app's own lists load`() {
        #expect(ContactWordLists.current.kin.matches(NormalizedText(["Mom"])))
    }

    // MARK: - Languages

    @Test
    func `Spanish kin words are left out for English speakers`() {
        #expect(!ContactWordLists.testing().kin.matches(NormalizedText(["T\u{ED}a"])))
        #expect(!ContactWordLists.testing(["en"]).kin.matches(NormalizedText(["Tia"])))
    }

    @Test
    func `Spanish kin words are added when the user prefers Spanish`() {
        let lists = ContactWordLists.testing(["es", "en"])

        #expect(lists.kin.matches(NormalizedText(["T\u{ED}a"])))
        #expect(lists.kin.matches(NormalizedText(["Mom"])))
    }

    @Test
    func `a language with no lists changes nothing`() {
        let lists = ContactWordLists.testing(["xx"])

        #expect(lists.kin.matches(NormalizedText(["Mom"])))
        #expect(!lists.kin.matches(NormalizedText(["T\u{ED}a"])))
        #expect(lists.business.matches(NormalizedText(["Plumber"])))
    }

    @Test
    func `the memorial blocklist does not depend on the language`() {
        #expect(ContactWordLists.testing(["es"]).blocklist.matches(NormalizedText(["RIP"])))
        #expect(ContactWordLists.testing(["xx"]).blocklist.matches(NormalizedText(["RIP"])))
    }

    @Test
    func `identifiers are reduced to language codes`() {
        let identifiers = ["es-US", "zh-Hans-CN", "en-GB", "pt_BR", ""]
        #expect(ContactWordLists.languageCodes(from: identifiers) == ["es", "zh", "en", "pt"])
    }

    @Test
    func `English is always first and codes are not repeated`() {
        #expect(ContactWordLists.activeLanguageCodes(for: []) == ["en"])
        #expect(ContactWordLists.activeLanguageCodes(for: ["es", "en", "es"]) == ["en", "es"])
    }

    @Test
    func `the preferred languages come from the system settings`() {
        #expect(ContactWordLists.preferredLanguageCodes == ContactWordLists.languageCodes(from: Locale.preferredLanguages))
    }

    // MARK: - Relation labels

    @Test(arguments: ["_$!<Sister>!$_", "_$!<Mother>!$_", "_$!<Parent>!$_", "_$!<Spouse>!$_", "_$!<Child>!$_", "cousin", "Sister",
                          "_$!<MotherInLaw>!$_", "_$!<FatherInLaw>!$_", "_$!<SisterInLaw>!$_", "_$!<BrotherInLaw>!$_", "_$!<GrandmotherFathersMother>!$_", "Grandfather", "wife"])
    func `family relation labels are kin`(label: String) {
        #expect(ContactWordLists.testing().isKinRelationLabel(label))
    }

    @Test(arguments: ["_$!<Friend>!$_", "_$!<Manager>!$_", "_$!<Assistant>!$_", "coworker", ""])
    func `other relation labels are not kin`(label: String) {
        #expect(!ContactWordLists.testing().isKinRelationLabel(label))
    }

    @Test
    func `camel case is spaced`() {
        #expect(ContactWordLists.spacingCamelCase(in: "MotherInLaw") == "Mother In Law")
        #expect(ContactWordLists.spacingCamelCase(in: "wife") == "wife")
        #expect(ContactWordLists.spacingCamelCase(in: "") == "")
        #expect(ContactWordLists.spacingCamelCase(in: "HVAC") == "HVAC")
    }

    @Test
    func `a relation without a label is not kin`() {
        #expect(!ContactWordLists.testing().isKinRelationLabel(nil))
    }

    @Test
    func `Spanish relation labels are kin only for Spanish speakers`() {
        #expect(ContactWordLists.testing(["es"]).isKinRelationLabel("Hermana"))
        #expect(!ContactWordLists.testing().isKinRelationLabel("Hermana"))
    }

    // MARK: - Loading

    @Test
    func `a bundle without the file fails to load`() {
        #expect(throws: ContactWordLists.Contents.LoadError.missingFile) {
            try ContactWordLists.Contents.load(from: Bundle(for: NSObject.self))
        }
    }

    @Test
    func `a bundle with a malformed file fails to load`() throws {
        let bundle = try makeBundle(containing: "{ \"kinWords\": { \"en\": [\"mom\"] } }")

        #expect(throws: ContactWordLists.Contents.LoadError.invalidContents) {
            try ContactWordLists.Contents.load(from: bundle)
        }
    }

    @Test
    func `a bundle with a valid file builds lists for its languages`() throws {
        let json = """
        {
          "blocklistWords": ["rip"],
          "blocklistEmoji": ["x"],
          "kinWords": { "en": ["mom"], "fr": ["maman"] },
          "kinRelationLabels": { "en": ["parent"] },
          "businessWords": { "en": ["plumber"] },
          "legalSuffixes": { "en": ["inc"] },
          "roleBasedEmailPrefixes": ["info"]
        }
        """
        let bundle = try makeBundle(containing: json)

        let english = try ContactWordLists.load(languageCodes: [], from: bundle)
        let french = try ContactWordLists.load(languageCodes: ["fr"], from: bundle)

        #expect(english.kin.matches(NormalizedText(["Mom"])))
        #expect(!english.kin.matches(NormalizedText(["Maman"])))
        #expect(french.kin.matches(NormalizedText(["Maman"])))
        #expect(french.roleBasedEmailPrefixes == ["info"])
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
