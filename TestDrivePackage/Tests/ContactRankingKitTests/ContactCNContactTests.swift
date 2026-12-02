import Contacts
import Foundation
import Testing
@testable import ContactRankingKit

struct ContactCNContactTests {

    @Test
    func `a system contact maps every field the ranking reads`() {
        let cnContact = CNMutableContact()
        cnContact.givenName = "Sarah"
        cnContact.familyName = "Johnson"
        cnContact.nickname = "SJ"
        cnContact.organizationName = "Acme"
        cnContact.contactType = .organization
        cnContact.phoneNumbers = [
            CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: "+1 (312) 555-0142")),
            CNLabeledValue(label: nil, value: CNPhoneNumber(stringValue: "555-0100")),
        ]
        cnContact.emailAddresses = [CNLabeledValue(label: CNLabelHome, value: "sarah@example.com" as NSString)]
        cnContact.birthday = DateComponents(month: 4, day: 12)
        cnContact.contactRelations = [
            CNLabeledValue(label: CNLabelContactRelationSister, value: CNContactRelation(name: "Jane Smith")),
            CNLabeledValue(label: nil, value: CNContactRelation(name: "Pat")),
        ]

        let contact = Contact(cnContact: cnContact)

        #expect(contact.contactId == cnContact.identifier)
        #expect(contact.firstName == "Sarah")
        #expect(contact.lastName == "Johnson")
        #expect(contact.nickname == "SJ")
        #expect(contact.organizationName == "Acme")
        #expect(contact.isOrganization)
        #expect(contact.phoneNumbers == ["13125550142", "5550100"])
        #expect(contact.formattedPhoneNumbers == ["+1 (312) 555-0142", "555-0100"])
        #expect(contact.phoneLabels == [CNLabelPhoneNumberMobile, nil])
        #expect(contact.emailAddresses == ["sarah@example.com"])
        #expect(contact.birthday == DateComponents(month: 4, day: 12))
        #expect(contact.relations == [
            ContactRelation(label: CNLabelContactRelationSister, name: "Jane Smith"),
            ContactRelation(label: nil, name: "Pat"),
        ])
    }

    @Test
    func `a person card is not an organization and has no photo or birthday`() {
        let cnContact = CNMutableContact()
        cnContact.givenName = "Sam"

        let contact = Contact(cnContact: cnContact)

        #expect(!contact.isOrganization)
        #expect(!contact.hasPhoto)
        #expect(contact.birthday == nil)
        #expect(contact.phoneNumbers.isEmpty)
        #expect(contact.emailAddresses.isEmpty)
        #expect(contact.relations.isEmpty)
    }

    @Test
    func `only the keys the heuristic needs are fetched`() {
        let keys = SystemContactsProvider.keysToFetch.compactMap { $0 as? String }

        #expect(keys.contains(CNContactImageDataAvailableKey))
        #expect(keys.contains(CNContactRelationsKey))
        #expect(!keys.contains(CNContactImageDataKey))
        #expect(!keys.contains(CNContactThumbnailImageDataKey))
        #expect(!keys.contains(CNContactNoteKey))
        #expect(keys.count == 10)
    }

    @Test
    func `reading the permission does not prompt`() {
        let status = SystemContactsProvider().authorizationStatus()
        #expect(status == CNContactStore.authorizationStatus(for: .contacts))
    }
}
