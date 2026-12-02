/// Why the ranking dropped a contact.
public nonisolated enum ExclusionReason: String, Sendable, CaseIterable {

    /// No phone and no email.
    case noWayToReach

    /// An organization card, or no given or family name.
    case businessCard

    /// A phone or email matches the user's own.
    case ownCard

    /// The name is only digits and punctuation.
    case nameIsOnlyNumber

    /// No email, and every number is toll-free, too short, or a fax.
    case onlyUnusableNumbers

    /// A memorial or negative word or emoji in the name or nickname.
    case memorialOrNegativeLabel
}
