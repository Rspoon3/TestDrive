import Foundation

/// A contact that survived the exclusions, with its score. Held in memory only and never saved or logged.
nonisolated struct RankedContact: Sendable, Identifiable {

    /// The ranked contact.
    let contact: Contact

    /// Whether the name or nickname has a kin word, which puts the contact first.
    let isKin: Bool

    /// The sum of every boost and penalty.
    let score: Int

    var id: String { contact.id }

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
