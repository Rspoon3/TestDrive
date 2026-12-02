import Foundation

/// A contact that survived the exclusions, with its score. Held in memory only and never saved or logged.
public nonisolated struct RankedContact: Sendable, Identifiable {

    /// The ranked contact.
    public let contact: Contact

    /// The boosts and penalties that applied, in the order the rules run.
    public let components: [ScoreComponent]

    /// Whether the contact is kin, which puts it first.
    public var isKin: Bool {
        components.contains(.kinWord)
    }

    /// The sum of every boost and penalty.
    public var score: Int {
        components.map(\.points).reduce(0, +)
    }

    public var id: String { contact.id }

    /// Orders kin first, then by score high to low, then by name A to Z.
    static func displayOrder(_ lhs: RankedContact, _ rhs: RankedContact) -> Bool {
        if lhs.isKin != rhs.isKin {
            return lhs.isKin
        }

        if lhs.score != rhs.score {
            return lhs.score > rhs.score
        }

        switch lhs.contact.fullName.localizedStandardCompare(rhs.contact.fullName) {
        case .orderedAscending: return true
        case .orderedDescending: return false
        case .orderedSame: return lhs.contact.contactId < rhs.contact.contactId
        }
    }
}
