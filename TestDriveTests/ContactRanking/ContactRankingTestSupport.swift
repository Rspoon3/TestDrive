import Foundation
@testable import TestDrive

/// Builds a contact with only the fields a test cares about.
func makeContact(
    id: String = UUID().uuidString,
    first: String,
    last: String,
    phones: [String] = [],
    emails: [String] = [],
    phoneLabels: [String?] = [],
    nickname: String = "",
    organizationName: String = "",
    isOrganization: Bool = false,
    hasPhoto: Bool = false,
    birthday: DateComponents? = nil
) -> Contact {
    Contact(
        contactId: id,
        firstName: first,
        lastName: last,
        phoneNumbers: phones,
        emailAddresses: emails,
        nickname: nickname,
        organizationName: organizationName,
        isOrganization: isOrganization,
        phoneLabels: phoneLabels,
        hasPhoto: hasPhoto,
        birthday: birthday
    )
}
