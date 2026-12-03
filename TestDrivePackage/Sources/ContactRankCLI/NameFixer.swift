import Contacts
import Foundation

/// Finds contacts whose whole name sits in the first name field, and splits the ones it is told to.
enum NameFixer {

    /// A contact whose first name field holds more than a first name.
    struct Candidate {
        let contact: CNContact
        let proposal: Proposal?
    }

    /// The name fields a contact would end up with.
    struct Proposal {
        let given: String
        let middle: String
        let family: String

        var text: String {
            [given, middle, family].filter { !$0.isEmpty }.joined(separator: " | ")
        }
    }

    private static let honorifics: Set<String> = ["mr", "mrs", "ms", "miss", "dr", "prof", "from"]

    private static let keys: [CNKeyDescriptor] = [
        CNContactTypeKey as CNKeyDescriptor,
        CNContactGivenNameKey as CNKeyDescriptor,
        CNContactMiddleNameKey as CNKeyDescriptor,
        CNContactFamilyNameKey as CNKeyDescriptor,
        CNContactNicknameKey as CNKeyDescriptor,
        CNContactOrganizationNameKey as CNKeyDescriptor,
        CNContactPhoneNumbersKey as CNKeyDescriptor,
        CNContactVCardSerialization.descriptorForRequiredKeys(),
    ]

    // MARK: - Finding

    /// Every person card with a first name of two or more words and no last name.
    static func candidates() throws -> [Candidate] {
        var found = [Candidate]()
        for contact in try allContacts() {
            let words = contact.givenName.split(whereSeparator: \.isWhitespace).map(String.init)
            let meaningful = words.filter { $0.contains(where: \.isLetter) && !honorifics.contains($0.filter(\.isLetter).lowercased()) }

            guard contact.contactType == .person,
                  contact.familyName.isEmpty,
                  meaningful.count >= 2,
                  !contact.givenName.contains(where: { "([".contains($0) })
            else {
                continue
            }
            found.append(Candidate(contact: contact, proposal: proposal(for: words)))
        }
        return found
    }

    /// Two words are first and last; three with an initial in the middle are first, middle and last. Anything else is left for a person.
    private static func proposal(for words: [String]) -> Proposal? {
        switch words.count {
        case 2 where words.allSatisfy({ $0.contains(where: \.isLetter) }):
            return Proposal(given: words[0], middle: "", family: words[1])
        case 3 where words[1].filter(\.isLetter).count == 1 && words[2].filter(\.isLetter).count > 1:
            return Proposal(given: words[0], middle: words[1], family: words[2])
        default:
            return nil
        }
    }

    // MARK: - Backup and apply

    /// Writes every contact to a vCard file, photos included.
    static func backUp(to path: String) throws -> Int {
        let contacts = try allContacts()
        try CNContactVCardSerialization.data(with: contacts).write(to: URL(fileURLWithPath: path))
        return contacts.count
    }

    /// Splits the named contacts' first name fields, returning how many were saved.
    /// With `asOrganization`, the whole name moves to the company field and the card becomes a company card instead.
    static func apply(to ids: Set<String>, candidates: [Candidate], asOrganization: Bool = false) throws -> Int {
        let store = CNContactStore()
        var count = 0

        for candidate in candidates where ids.contains(candidate.contact.identifier) {
            guard let mutable = candidate.contact.mutableCopy() as? CNMutableContact else {
                continue
            }
            let proposal = candidate.proposal ?? Proposal(given: candidate.contact.givenName, middle: "", family: "")
            if asOrganization {
                if mutable.organizationName.isEmpty { mutable.organizationName = candidate.contact.givenName }
                mutable.givenName = ""
                mutable.middleName = ""
                mutable.familyName = ""
                mutable.contactType = .organization
            } else {
                mutable.givenName = proposal.given
                mutable.middleName = proposal.middle
                mutable.familyName = proposal.family
            }

            let request = CNSaveRequest()
            request.update(mutable)
            do {
                try store.execute(request)
                count += 1
                print("updated \"\(candidate.contact.givenName)\" \u{2192} \(asOrganization ? "company card" : proposal.text)")
            } catch {
                print("FAILED \"\(candidate.contact.givenName)\": \(error)")
            }
        }
        return count
    }

    private static func allContacts() throws -> [CNContact] {
        let request = CNContactFetchRequest(keysToFetch: keys)
        request.unifyResults = false

        var contacts = [CNContact]()
        try CNContactStore().enumerateContacts(with: request) { contact, _ in contacts.append(contact) }
        return contacts
    }
}
