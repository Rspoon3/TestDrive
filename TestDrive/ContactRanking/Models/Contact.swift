import Foundation

/// A phone contact, copied from Fetch's `Contact` model with the extra fields the ranking heuristic reads.
nonisolated struct Contact: Sendable, Encodable, Identifiable {
    let contactId: String
    let firstName: String
    let lastName: String
    let source: String
    let phoneNumbers: [String]
    let formattedPhoneNumbers: [String]
    let emailAddresses: [String]

    /// The contact's thumbnail photo, which is never sent to the sync API.
    let thumbnailImageData: Data?

    // MARK: - Ranking fields

    /// The contact's nickname, or an empty string.
    let nickname: String

    /// The contact's organization name, or an empty string.
    let organizationName: String

    /// Whether the card is an organization card (`CNContactType.organization`).
    let isOrganization: Bool

    /// The raw `CNLabeledValue` label of each entry in ``phoneNumbers``, matched by index.
    let phoneLabels: [String?]

    /// Whether the contact has a photo, which is `imageDataAvailable` and avoids reading the image itself.
    let hasPhoto: Bool

    /// The contact's birthday, if there is one.
    let birthday: DateComponents?

    /// The related names on the card, such as "sister: Jane Smith".
    let relations: [ContactRelation]

    var id: String { contactId }

    /// Creates a contact.
    init(
        contactId: String,
        firstName: String,
        lastName: String,
        source: String = "PHONE_CONTACTS",
        phoneNumbers: [String] = [],
        formattedPhoneNumbers: [String] = [],
        emailAddresses: [String] = [],
        thumbnailImageData: Data? = nil,
        nickname: String = "",
        organizationName: String = "",
        isOrganization: Bool = false,
        phoneLabels: [String?] = [],
        hasPhoto: Bool? = nil,
        birthday: DateComponents? = nil,
        relations: [ContactRelation] = []
    ) {
        self.contactId = contactId
        self.firstName = firstName
        self.lastName = lastName
        self.source = source
        self.phoneNumbers = phoneNumbers
        self.formattedPhoneNumbers = formattedPhoneNumbers
        self.emailAddresses = emailAddresses
        self.thumbnailImageData = thumbnailImageData
        self.nickname = nickname
        self.organizationName = organizationName
        self.isOrganization = isOrganization
        self.phoneLabels = phoneLabels
        self.hasPhoto = hasPhoto ?? (thumbnailImageData != nil)
        self.birthday = birthday
        self.relations = relations
    }

    /// The keys sent to the sync API, which leave out the thumbnail and every ranking field.
    private enum CodingKeys: String, CodingKey {
        case contactId
        case firstName
        case lastName
        case source
        case phoneNumbers
        case formattedPhoneNumbers
        case emailAddresses
    }
}

// MARK: - Names

nonisolated extension Contact {

    /// The contact's full name, falling back to its last email or formatted phone number.
    var fullName: String {
        let hasFirstName = !firstName.isEmpty
        let hasLastName = !lastName.isEmpty
        let hasPhoneNumber = !phoneNumbers.isEmpty

        guard hasFirstName || hasLastName || hasPhoneNumber else {
            return emailAddresses.last ?? ""
        }

        guard hasFirstName || hasLastName else {
            return formattedPhoneNumbers.last ?? ""
        }

        guard hasFirstName else {
            return lastName
        }

        return (firstName + " " + lastName).trimmingCharacters(in: .whitespaces)
    }
}
