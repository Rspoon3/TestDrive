import Foundation
import Testing
@testable import ContactRankingKit

struct UserProfileTests {

    @Test
    func `a fresh device has an empty profile`() throws {
        let defaults = try makeDefaults()
        #expect(UserProfile.load(from: defaults) == UserProfile(lastName: ""))
    }

    @Test
    func `a saved profile loads back`() throws {
        let defaults = try makeDefaults()
        let profile = UserProfile(
            lastName: "Witherspoon", phoneNumbers: ["3125550199"], emailAddresses: ["me@example.com"]
        )

        profile.save(to: defaults)

        #expect(UserProfile.load(from: defaults) == profile)
    }

    private func makeDefaults() throws -> UserDefaults {
        let name = "UserProfileTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}
