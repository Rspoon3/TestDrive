public import Contacts

/// The part of the Contacts framework the contact list needs, so tests can stand in for the real store.
public nonisolated protocol ContactsProviding: Sendable {

    /// The current permission, which never prompts.
    func authorizationStatus() -> CNAuthorizationStatus

    /// Shows the system permission prompt and returns whether access was granted.
    func requestAccess() async throws -> Bool

    /// Every contact the app is allowed to see, with linked duplicates merged.
    func fetchContacts() async throws -> [Contact]
}
