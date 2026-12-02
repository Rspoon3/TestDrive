import Contacts
import ContactRankingKit
@testable import TestDrive

/// A stand-in for the system contact store that returns whatever a test sets up.
nonisolated final class MockContactsProvider: ContactsProviding, @unchecked Sendable {

    struct MockError: Error {}

    var status: CNAuthorizationStatus
    var statusAfterRequest: CNAuthorizationStatus?
    var accessResult: Result<Bool, any Error> = .success(true)
    var contactsResult: Result<[Contact], any Error> = .success([])

    init(status: CNAuthorizationStatus = .authorized, contacts: [Contact] = []) {
        self.status = status
        contactsResult = .success(contacts)
    }

    func authorizationStatus() -> CNAuthorizationStatus {
        status
    }

    func requestAccess() async throws -> Bool {
        let granted = try accessResult.get()
        if let statusAfterRequest {
            status = statusAfterRequest
        }
        return granted
    }

    func fetchContacts() async throws -> [Contact] {
        try contactsResult.get()
    }
}
