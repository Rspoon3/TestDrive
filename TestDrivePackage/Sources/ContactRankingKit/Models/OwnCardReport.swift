/// What the ranking found on the user's own card, so a missing kin boost can be explained.
public nonisolated struct OwnCardReport: Sendable, Equatable {

    /// How many contacts matched the user's phone or email.
    public let ownCardCount: Int

    /// Every related name on those cards.
    public let relations: [Relation]

    /// A report for when there is no own card.
    public static let empty = OwnCardReport(ownCardCount: 0, relations: [])

    /// One related name on the user's own card.
    public struct Relation: Sendable, Equatable, Identifiable {
        public let id: Int

        /// The label with the system's wrapping removed, such as "Spouse".
        public let label: String

        /// The related name as written on the card.
        public let name: String

        /// Whether the label counts as family.
        public let isFamilyLabel: Bool

        /// How many other contacts the name matches.
        public let matchCount: Int
    }
}
