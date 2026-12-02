import Foundation

/// Looks for results that are probably wrong, so they can be reviewed without reading every row.
public nonisolated struct ContactAuditor: Sendable {

    /// How much a finding matters.
    public enum Severity: String, Sendable {
        case warning
        case info
    }

    /// One result worth a second look.
    public struct Finding: Sendable, Equatable {
        public let severity: Severity
        public let contactID: String
        public let name: String
        public let message: String
    }

    private let ranker: ContactRanker
    private let profile: UserProfile

    private static let memorialLikeWords = WordList([
        "passed", "late", "memory", "memoriam", "remembrance", "angel", "heaven", "gone", "legacy",
    ])
    private static let memorialLikeEmoji: Set<Unicode.Scalar> = ["\u{1F56F}", "\u{1F607}", "\u{1F47C}", "\u{1FABD}", "\u{271D}"]
    /// Kin words that are also common given names, which are the ones worth a second look.
    private static let ambiguousKinWords = WordList(["tia", "tio", "son", "nana", "primo", "prima", "sis", "bro"])
    private static let familyLikeLabelWords = WordList([
        "law", "step", "grand", "half", "god", "parent", "child", "sibling", "spouse", "partner",
        "aunt", "uncle", "cousin", "nephew", "niece",
    ])

    /// Creates an auditor.
    /// - Parameters:
    ///   - ranker: The ranker whose results are reviewed.
    ///   - profile: The user's own details.
    public init(ranker: ContactRanker, profile: UserProfile) {
        self.ranker = ranker
        self.profile = profile
    }

    /// Every finding for the contacts, warnings first.
    public func audit(_ contacts: [Contact]) -> [Finding] {
        let evaluations = ranker.evaluate(contacts)

        let findings = evaluations.flatMap(findings(for:)) + ownCardFindings(in: contacts)
        return findings.sorted { $0.severity == .warning && $1.severity == .info }
    }

    // MARK: - Per-contact

    private func findings(for evaluation: ContactEvaluation) -> [Finding] {
        let contact = evaluation.contact

        switch evaluation {
        case .ranked(let ranked):
            return [
                kinWordWithSurnameFinding(ranked),
                memorialLikeFinding(contact),
            ].compactMap { $0 }
        case .excluded(_, let reason):
            return [strongSignalsFinding(contact, reason: reason)].compactMap { $0 }
        }
    }

    /// A kin word that is the whole first name on a contact that also has a surname, like "Tia Smith".
    private func kinWordWithSurnameFinding(_ ranked: RankedContact) -> Finding? {
        let contact = ranked.contact
        let firstName = NormalizedText([contact.firstName])
        let hasSurname = !contact.lastName.trimmingCharacters(in: .whitespaces).isEmpty

        guard
            ranked.isKin,
            hasSurname,
            firstName.words.count == 1,
            ranker.wordLists.kin.matches(firstName),
            Self.ambiguousKinWords.matches(firstName)
        else {
            return nil
        }
        return finding(.warning, contact, "Kin word \"\(contact.firstName)\" with a surname, which may be a given name")
    }

    /// A name that reads like a memorial but isn't on the blocklist.
    private func memorialLikeFinding(_ contact: Contact) -> Finding? {
        let text = contact.nameText
        guard Self.memorialLikeWords.matches(text) || text.containsAny(of: Self.memorialLikeEmoji) else {
            return nil
        }
        return finding(.warning, contact, "Ranked, but the name looks like a memorial and isn't on the blocklist")
    }

    /// An excluded contact that has the signs of a real relationship.
    private func strongSignalsFinding(_ contact: Contact, reason: ExclusionReason) -> Finding? {
        guard ![.ownCard, .memorialOrNegativeLabel, .noWayToReach].contains(reason) else {
            return nil
        }

        let hasKinWord = ranker.wordLists.kin.matches(contact.nameText)
        guard hasKinWord || (contact.hasPhoto && contact.birthday != nil) else {
            return nil
        }
        return finding(.warning, contact, "Excluded as \(reason.rawValue) despite looking like a real relationship")
    }

    // MARK: - Own card

    private func ownCardFindings(in contacts: [Contact]) -> [Finding] {
        let report = ranker.ownCardReport(in: contacts)
        let hasDetails = !profile.phoneNumbers.isEmpty || !profile.emailAddresses.isEmpty

        guard report.ownCardCount > 0 else {
            return hasDetails ? [ownCardFinding(.info, "Own card not found for the given phone or email")] : []
        }

        return report.relations.compactMap { relation in
            if relation.isFamilyLabel && relation.matchCount == 0 {
                return ownCardFinding(.warning, "\(relation.label): \(relation.name) is a family label but matches no contact")
            }
            if !relation.isFamilyLabel && Self.familyLikeLabelWords.matches(NormalizedText([relation.label])) {
                return ownCardFinding(.warning, "\(relation.label): \(relation.name) looks like family but the label isn't recognized")
            }
            return nil
        }
    }

    private func ownCardFinding(_ severity: Severity, _ message: String) -> Finding {
        Finding(severity: severity, contactID: "own-card", name: "Own card", message: message)
    }

    private func finding(_ severity: Severity, _ contact: Contact, _ message: String) -> Finding {
        Finding(severity: severity, contactID: contact.id, name: contact.fullName, message: message)
    }
}
