import Foundation

/// Drops bad contacts and puts the likely-real relationships first, on device with nothing saved or uploaded.
public nonisolated struct ContactRanker: Sendable {

    /// The user's last name with case and accents folded away, or an empty string.
    let ownLastName: String

    /// The user's phone numbers as match keys.
    let ownPhoneKeys: Set<String>

    /// The user's emails, trimmed and lowercased.
    let ownEmails: Set<String>

    /// The word lists for English and the user's other preferred languages.
    let wordLists: ContactWordLists

    /// Creates a ranker for the given user.
    /// - Parameters:
    ///   - me: The user's own details.
    ///   - wordLists: The word lists to match against, which default to the user's preferred languages.
    public init(me: UserProfile, wordLists: ContactWordLists = .current) {
        self.wordLists = wordLists
        ownLastName = Self.folded(me.lastName)
        ownPhoneKeys = Set(
            me.phoneNumbers
                .map(PhoneNumberRules.matchKey(for:))
                .filter { $0.count > PhoneNumberRules.shortNumberLimit }
        )
        ownEmails = Set(me.emailAddresses.map(Self.normalizedEmail(_:)).filter { !$0.isEmpty })
    }

    /// Drops the excluded contacts and orders the rest: kin first, then by score, then by name.
    ///
    /// The user's own card is found among the contacts, and the family it lists as related names count as kin.
    public func rank(_ contacts: [Contact]) -> [RankedContact] {
        evaluate(contacts)
            .compactMap(\.ranked)
            .sorted(by: RankedContact.displayOrder)
    }

    /// Every contact as either ranked or excluded with the reason, in the order given.
    public func evaluate(_ contacts: [Contact]) -> [ContactEvaluation] {
        let kinRelations = KinRelations(ownCards: contacts.filter(isOwnCard), wordLists: wordLists)

        return contacts.map { contact in
            if let reason = exclusionReason(for: contact) {
                return .excluded(contact, reason)
            }
            return .ranked(scored(contact, kinRelations: kinRelations))
        }
    }

    /// The contact with its score, or `nil` when an exclusion drops it.
    /// - Parameters:
    ///   - contact: The contact to score.
    ///   - kinRelations: The family named on the user's own card.
    func rankedContact(for contact: Contact, kinRelations: KinRelations = KinRelations()) -> RankedContact? {
        guard exclusionReason(for: contact) == nil else {
            return nil
        }

        return scored(contact, kinRelations: kinRelations)
    }

    /// The contact with its score, assuming no exclusion applies.
    private func scored(_ contact: Contact, kinRelations: KinRelations) -> RankedContact {
        let kin = hasKinWord(contact) || kinRelations.matches(contact)
        return RankedContact(contact: contact, components: scoreComponents(for: contact, isKin: kin))
    }

    // MARK: - Helpers

    /// Lowercased and accent-folded text with surrounding whitespace removed.
    static func folded(_ text: String) -> String {
        text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The email trimmed and lowercased.
    static func normalizedEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
