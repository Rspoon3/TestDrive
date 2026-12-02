import Foundation

/// The word lists the heuristic matches against, loaded from `WordLists/ContactWordLists.json`.
///
/// These are data, so tuning them never touches the logic.
nonisolated enum ContactWordLists {

    /// Memorial or negative words, matched as whole words in the name or nickname.
    static let blocklist = WordList(contents.blocklistWords)

    /// Memorial emoji, matched anywhere in the name or nickname.
    ///
    /// Only the first scalar of each emoji is kept, so a shared variation selector can't match other emoji.
    static let blocklistEmoji: Set<Unicode.Scalar> = Set(
        contents.blocklistEmoji.compactMap(\.unicodeScalars.first)
    )

    /// Family words, including the Spanish ones.
    static let kin = WordList(contents.kinWords)

    /// Business and trade words in the name or organization.
    static let business = WordList(contents.businessWords)

    /// Email local parts that belong to a role rather than a person, with symbols removed.
    static let roleBasedEmailPrefixes: Set<String> = Set(contents.roleBasedEmailPrefixes)

    // MARK: - Contents

    /// The lists as they appear in the JSON file.
    struct Contents: Decodable, Equatable {
        let blocklistWords: [String]
        let blocklistEmoji: [String]
        let kinWords: [String]
        let businessWords: [String]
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

    // MARK: - Private Helpers

    /// The decoded JSON file, which stops the app when it is missing or malformed.
    ///
    /// Silently using an empty blocklist would let memorial contacts through, so a bad file is fatal.
    private static let contents = try! Contents.load(from: .main)
}
