/// What the ranking found on the user's own card, so a missing kin boost can be explained.
nonisolated struct OwnCardReport: Sendable, Equatable {

    /// How many contacts matched the user's phone or email.
    let ownCardCount: Int

    /// Every related name on those cards.
    let relations: [Relation]

    /// A report for when there is no own card.
    static let empty = OwnCardReport(ownCardCount: 0, relations: [])

    /// One related name on the user's own card.
    struct Relation: Sendable, Equatable, Identifiable {
        let id: Int

        /// The label with the system's wrapping removed, such as "Spouse".
        let label: String

        /// The related name as written on the card.
        let name: String

        /// Whether the label counts as family.
        let isFamilyLabel: Bool

        /// How many other contacts the name matches.
        let matchCount: Int
    }
}
