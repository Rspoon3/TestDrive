public import Contacts

nonisolated extension Contact {

    /// Creates a contact from the keys in ``SystemContactsProvider/keysToFetch``.
    public init(cnContact: CNContact) {
        let phoneNumbers = cnContact.phoneNumbers

        self.init(
            contactId: cnContact.identifier,
            firstName: cnContact.givenName,
            lastName: cnContact.familyName,
            phoneNumbers: phoneNumbers.map { PhoneNumberRules.digits(in: $0.value.stringValue) },
            formattedPhoneNumbers: phoneNumbers.map(\.value.stringValue),
            emailAddresses: cnContact.emailAddresses.map { $0.value as String },
            nickname: cnContact.nickname,
            organizationName: cnContact.organizationName,
            isOrganization: cnContact.contactType == .organization,
            phoneLabels: phoneNumbers.map(\.label),
            hasPhoto: cnContact.imageDataAvailable,
            birthday: cnContact.birthday,
            relations: cnContact.contactRelations.map { ContactRelation(label: $0.label, name: $0.value.name) }
        )
    }
}
