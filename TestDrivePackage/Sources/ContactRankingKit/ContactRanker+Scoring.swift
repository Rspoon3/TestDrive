import Foundation

// MARK: - Scoring

nonisolated extension ContactRanker {

    /// Every boost and penalty that applies to the contact, in the order the rules run.
    func scoreComponents(for contact: Contact, isKin: Bool) -> [ScoreComponent] {
        let applied: [(ScoreComponent, Bool)] = [
            (.kinWord, isKin),
            (.photo, contact.hasPhoto),
            (.birthday, contact.birthday != nil),
            (.mobileNumber, hasMobileNumber(contact)),
            (.sameLastName, sharesLastName(contact)),
            (.businessSignal, hasBusinessSignal(contact)),
            (.thinName, !isKin && hasThinName(contact)),
            (.contextTag, hasContextTag(contact)),
        ]

        return applied.filter(\.1).map(\.0)
    }

    /// Whether the name or nickname has a kin word.
    func hasKinWord(_ contact: Contact) -> Bool {
        wordLists.kin.matches(contact.nameText)
    }

    // MARK: - Private Helpers

    private func hasMobileNumber(_ contact: Contact) -> Bool {
        contact.phoneNumbers.indices.contains { index in
            PhoneNumberRules.isMobile(label: contact.phoneLabel(at: index))
        }
    }

    private func sharesLastName(_ contact: Contact) -> Bool {
        let lastName = Self.folded(contact.lastName)
        return !ownLastName.isEmpty && lastName == ownLastName
    }

    /// Whether the name or organization has a trade word, the name has a company ending like "Inc", or an email is role-based like `info@`.
    ///
    /// Company endings in the organization are ignored because people work at companies like "Apple Inc.".
    private func hasBusinessSignal(_ contact: Contact) -> Bool {
        let nameText = NormalizedText([contact.firstName, contact.lastName, contact.nickname])
        let text = NormalizedText([contact.firstName, contact.lastName, contact.nickname, contact.organizationName])
        return wordLists.business.matches(text)
            || wordLists.legalSuffixes.matches(nameText)
            || contact.usableEmails.contains(where: isRoleBasedEmail)
    }

    func isRoleBasedEmail(_ email: String) -> Bool {
        let localPart = email.split(separator: "@", maxSplits: 1).first.map(String.init) ?? ""
        let symbolsRemoved = localPart.filter { $0.isLetter || $0.isNumber }
        return wordLists.roleBasedEmailPrefixes.contains(symbolsRemoved)
    }

    /// Whether there is no last name, or a one-letter last name like "Mike S.", which kin never get since "Mom" has none.
    ///
    /// A full name typed into the first name field, like "Brianna Wu", counts as having a last name.
    private func hasThinName(_ contact: Contact) -> Bool {
        if contact.lastName.contains(where: \.isLetter) {
            return contact.lastName.filter(\.isLetter).count <= 1
        }

        let words = contact.firstName.split(whereSeparator: \.isWhitespace)
            .filter { $0.contains(where: \.isLetter) && !Self.nonSurnameWords.contains($0.filter(\.isLetter).lowercased()) }
        guard words.count >= 2, !hasContextTag(contact), let lastWord = words.last else {
            return true
        }
        return lastWord.filter(\.isLetter).count <= 1
    }

    private static let nonSurnameWords: Set<String> = ["mr", "mrs", "ms", "miss", "dr", "prof", "from"]

    /// Whether the name has a tag after it, like "Mike from gym" or "Dana (work)".
    private func hasContextTag(_ contact: Contact) -> Bool {
        let name = contact.firstName + " " + contact.lastName + " " + contact.nickname
        if name.contains(where: { "([".contains($0) }) {
            return true
        }

        let words = contact.nameText.words
        guard let fromIndex = words.firstIndex(of: "from") else {
            return false
        }
        return fromIndex > words.startIndex && fromIndex < words.index(before: words.endIndex)
    }
}
