import ContactRankingKit
import Foundation

/// Builds a contact with only the fields a test cares about.
func makeContact(
    id: String = UUID().uuidString,
    first: String,
    last: String,
    phones: [String] = [],
    hasPhoto: Bool = false,
    relations: [ContactRelation] = []
) -> Contact {
    Contact(
        contactId: id,
        firstName: first,
        lastName: last,
        phoneNumbers: phones,
        hasPhoto: hasPhoto,
        relations: relations
    )
}
