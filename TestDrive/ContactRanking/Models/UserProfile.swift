import Foundation

/// The parts of the Fetch account the ranking compares contacts against.
nonisolated struct UserProfile: Sendable, Equatable {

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

// MARK: - Persistence

extension UserProfile {

    private enum Key {
        static let lastName = "userProfile.lastName"
        static let phoneNumbers = "userProfile.phoneNumbers"
        static let emailAddresses = "userProfile.emailAddresses"
    }

    /// The profile saved on this device, or an empty one.
    static func load(from defaults: UserDefaults = .standard) -> UserProfile {
        UserProfile(
            lastName: defaults.string(forKey: Key.lastName) ?? "",
            phoneNumbers: defaults.stringArray(forKey: Key.phoneNumbers) ?? [],
            emailAddresses: defaults.stringArray(forKey: Key.emailAddresses) ?? []
        )
    }

    /// Saves the profile on this device only.
    func save(to defaults: UserDefaults = .standard) {
        defaults.set(lastName, forKey: Key.lastName)
        defaults.set(phoneNumbers, forKey: Key.phoneNumbers)
        defaults.set(emailAddresses, forKey: Key.emailAddresses)
    }
}
