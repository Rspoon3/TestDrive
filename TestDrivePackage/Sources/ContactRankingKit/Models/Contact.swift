public import Foundation

/// A phone contact, copied from Fetch's `Contact` model with the extra fields the ranking heuristic reads.
public nonisolated struct Contact: Sendable, Encodable, Identifiable {
    public let contactId: String
    public let firstName: String
    public let lastName: String
    public let source: String
    public let phoneNumbers: [String]
    public let formattedPhoneNumbers: [String]
    public let emailAddresses: [String]

    /// The contact's thumbnail photo, which is never sent to the sync API.
    public let thumbnailImageData: Data?

    // MARK: - Ranking fields

    /// The contact's nickname, or an empty string.
    public let nickname: String

    /// The contact's organization name, or an empty string.
    public let organizationName: String

    /// Whether the card is an organization card (`CNContactType.organization`).
    public let isOrganization: Bool

    /// The raw `CNLabeledValue` label of each entry in ``phoneNumbers``, matched by index.
    public let phoneLabels: [String?]

    /// Whether the contact has a photo, which is `imageDataAvailable` and avoids reading the image itself.
    public let hasPhoto: Bool

    /// The contact's birthday, if there is one.
    public let birthday: DateComponents?

    /// The related names on the card, such as "sister: Jane Smith".
    public let relations: [ContactRelation]

    public var id: String { contactId }

    /// Creates a contact.
    public init(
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
    public var fullName: String {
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
