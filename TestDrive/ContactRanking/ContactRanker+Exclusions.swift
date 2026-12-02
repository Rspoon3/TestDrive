import Foundation

// MARK: - Exclusions

nonisolated extension ContactRanker {

    /// The first exclusion that applies to the contact, or `nil` when the contact stays.
    func exclusionReason(for contact: Contact) -> ExclusionReason? {
        if !contact.hasWayToReach {
            return .noWayToReach
        }

        if contact.isOrganization || !contact.hasPersonName {
            return .businessCard
        }

        if isOwnCard(contact) {
            return .ownCard
        }

        if contact.nameIsOnlyNumber {
            return .nameIsOnlyNumber
        }

        if contact.usableEmails.isEmpty && !contact.hasUsableNumber {
            return .onlyUnusableNumbers
        }

        if hasMemorialOrNegativeLabel(contact) {
            return .memorialOrNegativeLabel
        }

        return nil
    }

    // MARK: - Private Helpers

    /// Whether a phone or email on the contact matches the user's own, since iOS has no "me card" API.
    private func isOwnCard(_ contact: Contact) -> Bool {
        let phoneKeys = contact.phoneNumbers.map(PhoneNumberRules.matchKey(for:))
        if !ownPhoneKeys.isDisjoint(with: phoneKeys) {
            return true
        }

        return !ownEmails.isDisjoint(with: contact.usableEmails)
    }

    /// Whether the name or nickname has a blocklisted word or memorial emoji.
    private func hasMemorialOrNegativeLabel(_ contact: Contact) -> Bool {
        let text = contact.nameText
        return ContactWordLists.blocklist.matches(text) || text.containsAny(of: ContactWordLists.blocklistEmoji)
    }
}

// MARK: - Contact + Exclusion Inputs

nonisolated extension Contact {

    /// The emails that are not blank.
    var usableEmails: [String] {
        emailAddresses
            .map(ContactRanker.normalizedEmail(_:))
            .filter { !$0.isEmpty }
    }

    /// Whether the contact has any phone number or email.
    fileprivate var hasWayToReach: Bool {
        phoneNumbers.contains { !PhoneNumberRules.digits(in: $0).isEmpty } || !usableEmails.isEmpty
    }

    /// Whether the contact has a given or family name.
    fileprivate var hasPersonName: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Whether the name is only digits and punctuation, such as "555-0100".
    fileprivate var nameIsOnlyNumber: Bool {
        let name = firstName + lastName
        let hasDigit = name.contains(where: \.isWholeNumber)
        let hasOnlyNumberCharacters = name.allSatisfy { $0.isWholeNumber || $0.isPunctuation || $0.isSymbol || $0.isWhitespace }
        return hasDigit && hasOnlyNumberCharacters
    }

    /// Whether any number is not toll-free, longer than six digits, and not a fax.
    fileprivate var hasUsableNumber: Bool {
        phoneNumbers.enumerated().contains { index, number in
            PhoneNumberRules.isUsable(number, label: phoneLabel(at: index))
        }
    }

    /// The given name, family name, and nickname as normalized text.
    var nameText: NormalizedText {
        NormalizedText([firstName, lastName, nickname])
    }

    /// The label of the phone number at the index, if it has one.
    func phoneLabel(at index: Int) -> String? {
        phoneLabels.indices.contains(index) ? phoneLabels[index] : nil
    }
}
