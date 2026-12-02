import Foundation

/// A made-up address book in JSON, with optional expectations, so the ranking can be run and checked without a device.
public nonisolated struct ContactFixture: Codable, Sendable {

    /// A label for the fixture.
    public var name: String?

    /// The user's own details, for the own card and shared surname.
    public var me: Me?

    /// Language codes in addition to English, such as `["es"]`.
    public var languages: [String]?

    /// The contacts.
    public var contacts: [Entry]

    /// The user's own details.
    public struct Me: Codable, Sendable {
        public var lastName: String?
        public var phoneNumbers: [String]?
        public var emailAddresses: [String]?
    }

    /// One contact.
    public struct Entry: Codable, Sendable {
        public var id: String
        public var firstName: String?
        public var lastName: String?
        public var nickname: String?
        public var organizationName: String?
        public var isOrganization: Bool?
        public var hasPhoto: Bool?
        public var birthday: Birthday?
        public var phones: [Phone]?
        public var emails: [String]?
        public var relations: [Relation]?
        public var expect: Expectation?

        public struct Birthday: Codable, Sendable {
            public var month: Int
            public var day: Int
        }

        public struct Phone: Codable, Sendable {
            public var number: String
            public var label: String?
        }

        public struct Relation: Codable, Sendable {
            public var label: String?
            public var name: String
        }
    }

    /// What the ranking should do with a contact. Only the fields that are set are checked.
    public struct Expectation: Codable, Sendable {

        /// The exclusion reason's name, such as `ownCard`.
        public var excluded: String?

        /// Whether the contact is kin.
        public var kin: Bool?

        /// The exact score.
        public var score: Int?

        /// The exact score components, such as `["photo", "businessSignal"]`.
        public var components: [String]?

        /// Ids of contacts this one must rank above.
        public var outranks: [String]?
    }
}

// MARK: - Loading

extension ContactFixture {

    /// Reads a fixture from a JSON file.
    public static func load(from url: URL) throws -> ContactFixture {
        try JSONDecoder().decode(ContactFixture.self, from: Data(contentsOf: url))
    }

    /// The user's details, or an empty profile.
    public var profile: UserProfile {
        UserProfile(
            lastName: me?.lastName ?? "",
            phoneNumbers: me?.phoneNumbers ?? [],
            emailAddresses: me?.emailAddresses ?? []
        )
    }

    /// The fixture's contacts as the model the ranking reads.
    public var models: [Contact] {
        contacts.map(\.model)
    }

    /// A ranker for the fixture's user and languages.
    public func makeRanker() throws -> ContactRanker {
        ContactRanker(me: profile, wordLists: try ContactWordLists.load(languageCodes: languages ?? []))
    }
}

extension ContactFixture.Entry {

    /// The contact as the model the ranking reads.
    public var model: Contact {
        let phones = phones ?? []

        return Contact(
            contactId: id,
            firstName: firstName ?? "",
            lastName: lastName ?? "",
            phoneNumbers: phones.map { PhoneNumberRules.digits(in: $0.number) },
            formattedPhoneNumbers: phones.map(\.number),
            emailAddresses: emails ?? [],
            nickname: nickname ?? "",
            organizationName: organizationName ?? "",
            isOrganization: isOrganization ?? false,
            phoneLabels: phones.map(\.label),
            hasPhoto: hasPhoto ?? false,
            birthday: birthday.map { DateComponents(month: $0.month, day: $0.day) },
            relations: (relations ?? []).map { ContactRelation(label: $0.label, name: $0.name) }
        )
    }
}
