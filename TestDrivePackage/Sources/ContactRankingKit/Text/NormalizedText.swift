import Foundation

/// Name text lowercased, accent-folded, and split into whole words, so word lists match whole words only.
nonisolated struct NormalizedText: Sendable {

    /// The words in order, with apostrophes dropped and every other symbol treated as a separator.
    let words: [String]

    /// The words as a set, for single-word lookups.
    let wordSet: Set<String>

    /// The words joined by single spaces and padded with a space on each side, for phrase lookups.
    private let padded: String

    /// The unicode scalars of the original text, for emoji lookups.
    private let scalars: Set<Unicode.Scalar>

    /// Normalizes and combines the given strings.
    init(_ parts: [String]) {
        words = parts.flatMap(Self.words(in:))
        wordSet = Set(words)
        padded = " " + words.joined(separator: " ") + " "
        scalars = Set(parts.flatMap { $0.unicodeScalars })
    }

    /// Whether the text holds the phrase as whole words, such as "in memory" inside "Dad in memory".
    func contains(phrase: String) -> Bool {
        padded.contains(" " + phrase + " ")
    }

    /// Whether the original text holds any of the scalars.
    func containsAny(of emojiScalars: Set<Unicode.Scalar>) -> Bool {
        !scalars.isDisjoint(with: emojiScalars)
    }

    /// Lowercased, accent-folded words, so "Mamá" and "R.I.P." become "mama" and "r", "i", "p".
    static func words(in text: String) -> [String] {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "\u{2019}", with: "")
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }
}
