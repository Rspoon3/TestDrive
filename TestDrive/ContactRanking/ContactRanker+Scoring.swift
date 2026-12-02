import Foundation

// MARK: - Scoring

nonisolated extension ContactRanker {

    /// The sum of every boost and penalty that applies to the contact.
    func score(for contact: Contact, isKin: Bool) -> Int {
        var score = 0

        if isKin { score += ContactRankingScore.kinWord }
        if contact.hasPhoto { score += ContactRankingScore.hasPhoto }
        if contact.birthday != nil { score += ContactRankingScore.hasBirthday }
        if hasMobileNumber(contact) { score += ContactRankingScore.hasMobileNumber }
        if sharesLastName(contact) { score += ContactRankingScore.sameLastName }

        if hasBusinessSignal(contact) { score += ContactRankingScore.businessSignal }
        if hasThinName(contact) { score += ContactRankingScore.thinName }
        if hasContextTag(contact) { score += ContactRankingScore.contextTag }

        return score
    }

    /// Whether the name or nickname has a kin word.
    func hasKinWord(_ contact: Contact) -> Bool {
        ContactWordLists.kin.matches(contact.nameText)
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

    /// Whether the name or organization has a business word, or an email is role-based like `info@`.
    private func hasBusinessSignal(_ contact: Contact) -> Bool {
        let text = NormalizedText([contact.firstName, contact.lastName, contact.nickname, contact.organizationName])
        return ContactWordLists.business.matches(text) || contact.usableEmails.contains(where: isRoleBasedEmail)
    }

    private func isRoleBasedEmail(_ email: String) -> Bool {
        let localPart = email.split(separator: "@", maxSplits: 1).first.map(String.init) ?? ""
        let symbolsRemoved = localPart.filter { $0.isLetter || $0.isNumber }
        return ContactWordLists.roleBasedEmailPrefixes.contains(symbolsRemoved)
    }

    /// Whether there is no last name, or a one-letter last name like "Mike S.".
    private func hasThinName(_ contact: Contact) -> Bool {
        contact.lastName.filter(\.isLetter).count <= 1
    }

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
