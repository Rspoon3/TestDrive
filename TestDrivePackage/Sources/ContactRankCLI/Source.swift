import ContactRankingKit
import Foundation

/// Where the contacts come from and who the user is.
struct Source {
    let contacts: [Contact]
    let ranker: ContactRanker
    let profile: UserProfile
    let fixture: ContactFixture?

    /// Loads a fixture file, letting flags override its user and languages.
    static func fixture(at path: String, arguments: Arguments) throws -> Source {
        var fixture = try ContactFixture.load(from: URL(filePath: path))
        if let languages = arguments.list("lang") {
            fixture.languages = languages
        }

        let profile = profile(from: arguments, fallback: fixture.profile)
        let wordLists = try ContactWordLists.load(languageCodes: fixture.languages ?? [])
        return Source(
            contacts: fixture.models,
            ranker: ContactRanker(me: profile, wordLists: wordLists),
            profile: profile,
            fixture: fixture
        )
    }

    /// Reads the Mac's real address book.
    static func addressBook(arguments: Arguments) async throws -> Source {
        let provider = SystemContactsProvider()

        switch provider.authorizationStatus() {
        case .notDetermined:
            guard try await provider.requestAccess() else {
                Output.fail("Contacts access was declined.")
            }
        case .denied, .restricted:
            Output.fail("Contacts access is off. Allow it for your terminal in System Settings > Privacy & Security > Contacts.")
        default:
            break
        }

        let languages = arguments.list("lang") ?? ContactWordLists.preferredLanguageCodes
        let profile = profile(from: arguments, fallback: UserProfile(lastName: ""))
        return Source(
            contacts: try await provider.fetchContacts(),
            ranker: ContactRanker(me: profile, wordLists: try ContactWordLists.load(languageCodes: languages)),
            profile: profile,
            fixture: nil
        )
    }

    private static func profile(from arguments: Arguments, fallback: UserProfile) -> UserProfile {
        UserProfile(
            lastName: arguments.value("me-last") ?? fallback.lastName,
            phoneNumbers: arguments.value("me-phone").map { [$0] } ?? fallback.phoneNumbers,
            emailAddresses: arguments.value("me-email").map { [$0] } ?? fallback.emailAddresses
        )
    }
}
