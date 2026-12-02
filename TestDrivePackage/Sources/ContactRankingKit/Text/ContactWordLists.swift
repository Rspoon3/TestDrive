import Foundation

/// The word lists the heuristic matches against, loaded from `WordLists/ContactWordLists.json`.
///
/// These are data, so tuning them never touches the logic. English is always used, and the lists for
/// any other language only apply when the user prefers that language.
public nonisolated struct ContactWordLists: Sendable {

    /// The language that is always used.
    static let defaultLanguageCode = "en"

    /// Memorial or negative words, matched as whole words in the name or nickname.
    ///
    /// Not tied to a language, because missing a memorial contact is worse than dropping a good one.
    let blocklist: WordList

    /// Memorial emoji, matched anywhere in the name or nickname.
    ///
    /// Only the first scalar of each emoji is kept, so a shared variation selector can't match other emoji.
    let blocklistEmoji: Set<Unicode.Scalar>

    /// Family words in English and the user's other languages.
    let kin: WordList

    /// Relation labels that mean family but aren't kin words, like "parent" and "spouse".
    let kinRelationLabels: WordList

    /// Business and trade words in English and the user's other languages.
    let business: WordList

    /// Company endings like "Inc" and "LLC", which only count in a person's own name, since employers have them too.
    let legalSuffixes: WordList

    /// Email local parts that belong to a role rather than a person, with symbols removed.
    let roleBasedEmailPrefixes: Set<String>

    // MARK: - Initializer

    /// Creates the lists for English plus the given languages.
    /// - Parameters:
    ///   - contents: The decoded JSON file.
    ///   - languageCodes: Language codes such as `es`, in addition to English.
    init(contents: Contents, languageCodes: [String]) {
        let activeCodes = Self.activeLanguageCodes(for: languageCodes)

        blocklist = WordList(contents.blocklistWords)
        blocklistEmoji = Set(contents.blocklistEmoji.compactMap(\.unicodeScalars.first))
        kin = WordList(activeCodes.flatMap { contents.kinWords[$0] ?? [] })
        kinRelationLabels = WordList(activeCodes.flatMap { contents.kinRelationLabels[$0] ?? [] })
        business = WordList(activeCodes.flatMap { contents.businessWords[$0] ?? [] })
        legalSuffixes = WordList(activeCodes.flatMap { contents.legalSuffixes[$0] ?? [] })
        roleBasedEmailPrefixes = Set(contents.roleBasedEmailPrefixes)
    }

    // MARK: - Relations

    /// Whether a relation label such as "_$!<Sister>!$_" or "cousin" means family.
    func isKinRelationLabel(_ label: String?) -> Bool {
        guard let label else {
            return false
        }

        let text = NormalizedText([Self.spacingCamelCase(in: label)])
        return kin.matches(text) || kinRelationLabels.matches(text)
    }

    /// Puts a space at each lowercase-to-uppercase change, so the system's "MotherInLaw" becomes "Mother In Law".
    static func spacingCamelCase(in text: String) -> String {
        var result = ""
        var previous: Character?

        for character in text {
            if let previous, previous.isLowercase, character.isUppercase {
                result.append(" ")
            }
            result.append(character)
            previous = character
        }
        return result
    }

    // MARK: - Loading

    /// The lists for the languages the user prefers, which stop the app when the file is missing or malformed.
    ///
    /// Silently using an empty blocklist would let memorial contacts through, so a bad file is fatal.
    public static let current = try! load(languageCodes: preferredLanguageCodes)

    /// Reads the JSON file in the bundle and builds the lists.
    /// - Parameters:
    ///   - languageCodes: Language codes in addition to English, which default to the user's preferred languages.
    ///   - bundle: The bundle holding the JSON file.
    public static func load(languageCodes: [String] = preferredLanguageCodes) throws -> ContactWordLists {
        try load(languageCodes: languageCodes, from: .module)
    }

    /// Reads the JSON file in the given bundle and builds the lists.
    static func load(languageCodes: [String], from bundle: Bundle) throws -> ContactWordLists {
        ContactWordLists(contents: try Contents.load(from: bundle), languageCodes: languageCodes)
    }

    // MARK: - Languages

    /// The language codes of the user's preferred languages, in priority order.
    public static var preferredLanguageCodes: [String] {
        languageCodes(from: Locale.preferredLanguages)
    }

    /// Reduces identifiers like "es-US" and "zh-Hans-CN" to language codes like "es" and "zh".
    static func languageCodes(from identifiers: [String]) -> [String] {
        identifiers.compactMap { Locale.Language(identifier: $0).languageCode?.identifier }
    }

    /// English first, then the other languages in order, without repeats.
    static func activeLanguageCodes(for languageCodes: [String]) -> [String] {
        var seen = Set<String>()
        return ([defaultLanguageCode] + languageCodes).filter { seen.insert($0).inserted }
    }

    // MARK: - Contents

    /// The lists as they appear in the JSON file.
    struct Contents: Decodable, Equatable {
        let blocklistWords: [String]
        let blocklistEmoji: [String]

        /// Family words by language code.
        let kinWords: [String: [String]]

        /// Relation labels that mean family, by language code.
        let kinRelationLabels: [String: [String]]

        /// Business and trade words by language code.
        let businessWords: [String: [String]]

        /// Company endings by language code.
        let legalSuffixes: [String: [String]]

        let roleBasedEmailPrefixes: [String]

        /// Why the file couldn't be read.
        enum LoadError: Error {
            case missingFile
            case invalidContents
        }

        /// Reads the JSON file in the bundle.
        static func load(from bundle: Bundle) throws -> Contents {
            guard
                let url = bundle.url(forResource: "ContactWordLists", withExtension: "json"),
                let data = try? Data(contentsOf: url)
            else {
                throw LoadError.missingFile
            }

            guard let contents = try? JSONDecoder().decode(Contents.self, from: data) else {
                throw LoadError.invalidContents
            }
            return contents
        }
    }
}
