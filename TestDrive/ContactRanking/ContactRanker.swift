import Foundation

/// Drops bad contacts and puts the likely-real relationships first, on device with nothing saved or uploaded.
nonisolated struct ContactRanker: Sendable {

    /// The user's last name with case and accents folded away, or an empty string.
    let ownLastName: String

    /// The user's phone numbers as match keys.
    let ownPhoneKeys: Set<String>

    /// The user's emails, trimmed and lowercased.
    let ownEmails: Set<String>

    /// Creates a ranker for the given user.
    init(me: UserProfile) {
        ownLastName = Self.folded(me.lastName)
        ownPhoneKeys = Set(
            me.phoneNumbers
                .map(PhoneNumberRules.matchKey(for:))
                .filter { $0.count > PhoneNumberRules.shortNumberLimit }
        )
        ownEmails = Set(me.emailAddresses.map(Self.normalizedEmail(_:)).filter { !$0.isEmpty })
    }

    /// Drops the excluded contacts and orders the rest: kin first, then by score, then by name.
    func rank(_ contacts: [Contact]) -> [RankedContact] {
        contacts
            .compactMap(rankedContact(for:))
            .sorted(by: RankedContact.displayOrder)
    }

    /// The contact with its score, or `nil` when an exclusion drops it.
    func rankedContact(for contact: Contact) -> RankedContact? {
        guard exclusionReason(for: contact) == nil else {
            return nil
        }

        let kin = hasKinWord(contact)
        return RankedContact(contact: contact, isKin: kin, score: score(for: contact, isKin: kin))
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
