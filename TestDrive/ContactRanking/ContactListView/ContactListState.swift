/// Where the contact list is in the permission and loading flow.
enum ContactListState: Equatable {

    /// Reading the current permission.
    case checkingPermission

    /// Permission hasn't been asked for, so the explanation screen shows first.
    case needsPermission

    /// Permission was denied or restricted.
    case denied

    /// Fetching and ranking contacts.
    case loading

    /// The ranked contacts are ready.
    case loaded

    /// Fetching contacts failed.
    case failed
}
