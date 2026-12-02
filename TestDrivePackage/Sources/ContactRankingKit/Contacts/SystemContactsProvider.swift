public import Contacts

/// Reads contacts from the system `CNContactStore`.
public nonisolated struct SystemContactsProvider: ContactsProviding {

    /// Creates a provider that reads the system contact store.
    public init() {}


    /// The only keys fetched, which leave out notes (they need an entitlement) and the photo itself.
    static let keysToFetch: [CNKeyDescriptor] = [
        CNContactTypeKey as CNKeyDescriptor,
        CNContactOrganizationNameKey as CNKeyDescriptor,
        CNContactGivenNameKey as CNKeyDescriptor,
        CNContactFamilyNameKey as CNKeyDescriptor,
        CNContactNicknameKey as CNKeyDescriptor,
        CNContactPhoneNumbersKey as CNKeyDescriptor,
        CNContactEmailAddressesKey as CNKeyDescriptor,
        CNContactImageDataAvailableKey as CNKeyDescriptor,
        CNContactBirthdayKey as CNKeyDescriptor,
        CNContactRelationsKey as CNKeyDescriptor,
    ]

    public func authorizationStatus() -> CNAuthorizationStatus {
        CNContactStore.authorizationStatus(for: .contacts)
    }

    public func requestAccess() async throws -> Bool {
        try await CNContactStore().requestAccess(for: .contacts)
    }

    public func fetchContacts() async throws -> [Contact] {
        try await Task.detached {
            let request = CNContactFetchRequest(keysToFetch: Self.keysToFetch)
            request.unifyResults = true

            var contacts = [Contact]()
            try CNContactStore().enumerateContacts(with: request) { contact, _ in
                contacts.append(Contact(cnContact: contact))
            }
            return contacts
        }.value
    }
}
