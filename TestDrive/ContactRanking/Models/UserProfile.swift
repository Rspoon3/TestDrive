import Foundation

/// The parts of the Fetch account the ranking compares contacts against.
nonisolated struct UserProfile: Sendable {

    /// The user's last name, used for the shared surname boost.
    let lastName: String

    /// The user's phone numbers, in any format.
    let phoneNumbers: [String]

    /// The user's email addresses.
    let emailAddresses: [String]

    /// Creates a profile.
    init(lastName: String, phoneNumbers: [String] = [], emailAddresses: [String] = []) {
        self.lastName = lastName
        self.phoneNumbers = phoneNumbers
        self.emailAddresses = emailAddresses
    }
}
