import Foundation

/// A list of words and phrases that match whole words in normalized text.
nonisolated struct WordList: Sendable {
    private let singleWords: Set<String>
    private let phrases: [String]

    /// Creates a list, normalizing each entry the same way the text is normalized.
    init(_ entries: [String]) {
        var singleWords = Set<String>()
        var phrases = [String]()

        for entry in entries {
            let words = NormalizedText.words(in: entry)
            switch words.count {
            case 0: continue
            case 1: singleWords.insert(words[0])
            default: phrases.append(words.joined(separator: " "))
            }
        }

        self.singleWords = singleWords
        self.phrases = phrases
    }

    /// Whether the text holds any entry as whole words.
    func matches(_ text: NormalizedText) -> Bool {
        !singleWords.isDisjoint(with: text.wordSet) || phrases.contains(where: text.contains(phrase:))
    }
}
