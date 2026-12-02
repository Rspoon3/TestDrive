/// What the ranking decided about one contact.
public nonisolated enum ContactEvaluation: Sendable {

    /// The contact stayed and has a score.
    case ranked(RankedContact)

    /// An exclusion dropped the contact.
    case excluded(Contact, ExclusionReason)

    /// The ranked contact, or `nil` when it was excluded.
    public var ranked: RankedContact? {
        switch self {
        case .ranked(let ranked): ranked
        case .excluded: nil
        }
    }

    /// The contact either way.
    public var contact: Contact {
        switch self {
        case .ranked(let ranked): ranked.contact
        case .excluded(let contact, _): contact
        }
    }
}
