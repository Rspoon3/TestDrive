import Foundation
import Testing
@testable import ContactRankingKit

struct ContactTests {

    @Test
    func `the identifier is the contact identifier`() {
        #expect(makeContact(id: "abc", first: "A", last: "B").id == "abc")
    }

    @Test
    func `a nameless contact with raw numbers but no formatted numbers has an empty full name`() {
        let contact = Contact(contactId: "1", firstName: "", lastName: "", phoneNumbers: ["3125550142"])
        #expect(contact.fullName == "")
    }

    @Test
    func `a thumbnail means the contact has a photo unless told otherwise`() {
        let thumbnail = Data([0x01])
        let derived = Contact(contactId: "1", firstName: "A", lastName: "B", thumbnailImageData: thumbnail)
        let overridden = Contact(
            contactId: "1", firstName: "A", lastName: "B", thumbnailImageData: thumbnail, hasPhoto: false
        )
        let none = Contact(contactId: "1", firstName: "A", lastName: "B")
        #expect(derived.hasPhoto)
        #expect(!overridden.hasPhoto)
        #expect(!none.hasPhoto)
    }

    @Test
    func `encoding sends only the sync API keys`() throws {
        let contact = Contact(
            contactId: "id",
            firstName: "Harper",
            lastName: "Ellis",
            phoneNumbers: ["3125468790"],
            emailAddresses: ["harper@example.com"],
            thumbnailImageData: Data([0x01]),
            nickname: "H",
            organizationName: "Org",
            isOrganization: true,
            phoneLabels: ["mobile"],
            hasPhoto: true,
            birthday: DateComponents(month: 1, day: 2)
        )

        let data = try JSONEncoder().encode(contact)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(Set(object.keys) == [
            "contactId", "firstName", "lastName", "source",
            "phoneNumbers", "formattedPhoneNumbers", "emailAddresses",
        ])
    }

    // MARK: - Full name

    @Test
    func `the full name joins the first and last name`() {
        #expect(makeContact(first: "Harper", last: "Ellis", phones: ["1"]).fullName == "Harper Ellis")
    }

    @Test
    func `the full name has no trailing space without a last name`() {
        #expect(makeContact(first: "Mom", last: "").fullName == "Mom")
    }

    @Test
    func `the full name is the last name without a first name`() {
        #expect(makeContact(first: "", last: "Ellis").fullName == "Ellis")
    }

    @Test
    func `a nameless contact shows its last formatted phone number`() {
        let contact = Contact(
            contactId: "1",
            firstName: "",
            lastName: "",
            phoneNumbers: ["1", "2"],
            formattedPhoneNumbers: ["(1)", "(2)"]
        )
        #expect(contact.fullName == "(2)")
    }

    @Test
    func `a nameless contact without a phone shows its last email`() {
        let contact = makeContact(first: "", last: "", emails: ["a@example.com", "b@example.com"])
        #expect(contact.fullName == "b@example.com")
    }

    @Test
    func `a contact with nothing has an empty full name`() {
        #expect(makeContact(first: "", last: "").fullName == "")
    }
}
