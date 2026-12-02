import Foundation

/// The family named in the related names of the user's own card, used to mark contacts as kin.
nonisolated struct KinRelations: Sendable {

    /// The related names as words, such as `["jane", "smith"]`.
    private let relatedNames: [[String]]

    /// Creates an empty set that matches no one.
    init() {
        relatedNames = []
    }

    /// Creates the set from the given related names.
    init(relatedNames: [String]) {
        self.relatedNames = relatedNames
            .map(NormalizedText.words(in:))
            .filter { !$0.isEmpty }
    }

    /// Creates the set from the related names with a family label on the user's own card or cards.
    init(ownCards: [Contact], wordLists: ContactWordLists) {
        self.init(
            relatedNames: ownCards
                .flatMap(\.relations)
                .filter { wordLists.isKinRelationLabel($0.label) }
                .map(\.name)
        )
    }

    /// Whether the contact's name is one of the related names.
    ///
    /// A multi-word name matches when every word is in the contact's name, which allows for middle names,
    /// or when every word of a first-and-last contact name is in it, which allows for titles like "Mr.".
    /// A single word matches only a contact named exactly that, so "Jane" doesn't mark every Jane as kin.
    func matches(_ contact: Contact) -> Bool {
        guard !relatedNames.isEmpty else {
            return false
        }

        let name = NormalizedText.words(in: contact.firstName) + NormalizedText.words(in: contact.lastName)
        let nickname = NormalizedText.words(in: contact.nickname)
        let nameWords = Set(name)

        return relatedNames.contains { related in
            if related.count == 1 {
                return name == related || nickname == related
            }

            let relatedWords = Set(related)
            let relatedHasEveryNameWord = name.count >= 2 && name.allSatisfy(relatedWords.contains)
            return related.allSatisfy(nameWords.contains) || relatedHasEveryNameWord
        }
    }
}
