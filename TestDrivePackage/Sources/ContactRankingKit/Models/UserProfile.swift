public import Foundation

/// The parts of the Fetch account the ranking compares contacts against.
public nonisolated struct UserProfile: Sendable, Equatable {

    /// The user's last name, used for the shared surname boost.
    public let lastName: String

    /// The user's phone numbers, in any format.
    public let phoneNumbers: [String]

    /// The user's email addresses.
    public let emailAddresses: [String]

    /// Creates a profile.
    public init(lastName: String, phoneNumbers: [String] = [], emailAddresses: [String] = []) {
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
    public static func load(from defaults: UserDefaults = .standard) -> UserProfile {
        UserProfile(
            lastName: defaults.string(forKey: Key.lastName) ?? "",
            phoneNumbers: defaults.stringArray(forKey: Key.phoneNumbers) ?? [],
            emailAddresses: defaults.stringArray(forKey: Key.emailAddresses) ?? []
        )
    }

    /// Saves the profile on this device only.
    public func save(to defaults: UserDefaults = .standard) {
        defaults.set(lastName, forKey: Key.lastName)
        defaults.set(phoneNumbers, forKey: Key.phoneNumbers)
        defaults.set(emailAddresses, forKey: Key.emailAddresses)
    }
}
