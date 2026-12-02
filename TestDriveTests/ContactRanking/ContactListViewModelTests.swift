import Contacts
import ContactRankingKit
import Foundation
import Testing
@testable import TestDrive

@MainActor
struct ContactListViewModelTests {

    private let mom = makeContact(id: "mom", first: "Mom", last: "", phones: ["3125550101"])
    private let sarah = makeContact(id: "sarah", first: "Sarah", last: "Johnson", phones: ["3125550102"], hasPhoto: true)
    private let memorial = makeContact(id: "memorial", first: "Dad RIP", last: "", phones: ["3125550103"])

    // MARK: - Permission

    @Test
    func `the flow starts by checking permission`() {
        let viewModel = ContactListViewModel(provider: MockContactsProvider())
        #expect(viewModel.state == .checkingPermission)
    }

    @Test
    func `an undetermined permission shows the explanation without loading`() async {
        let viewModel = ContactListViewModel(provider: MockContactsProvider(status: .notDetermined, contacts: [mom]))

        await viewModel.start()

        #expect(viewModel.state == .needsPermission)
        #expect(viewModel.rankedContacts.isEmpty)
    }

    @Test(arguments: [CNAuthorizationStatus.denied, .restricted])
    func `a denied or restricted permission shows the denied state`(status: CNAuthorizationStatus) async {
        let viewModel = ContactListViewModel(provider: MockContactsProvider(status: status, contacts: [mom]))

        await viewModel.start()

        #expect(viewModel.state == .denied)
        #expect(viewModel.rankedContacts.isEmpty)
    }

    @Test
    func `granted permission loads the contacts in rank order`() async {
        let viewModel = ContactListViewModel(provider: MockContactsProvider(contacts: [sarah, mom]))

        await viewModel.start()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.rankedContacts.map(\.id) == ["mom", "sarah"])
        #expect(!viewModel.isLimitedAccess)
    }

    @Test
    func `limited access ranks what comes back and is not an error`() async {
        let viewModel = ContactListViewModel(provider: MockContactsProvider(status: .limited, contacts: [sarah]))

        await viewModel.start()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.isLimitedAccess)
        #expect(viewModel.rankedContacts.map(\.id) == ["sarah"])
    }

    // MARK: - Requesting access

    @Test
    func `granting access loads the contacts`() async {
        let provider = MockContactsProvider(status: .notDetermined, contacts: [mom])
        provider.statusAfterRequest = .authorized
        let viewModel = ContactListViewModel(provider: provider)

        await viewModel.requestAccess()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.rankedContacts.map(\.id) == ["mom"])
        #expect(!viewModel.isLimitedAccess)
    }

    @Test
    func `granting limited access is noted`() async {
        let provider = MockContactsProvider(status: .notDetermined, contacts: [mom])
        provider.statusAfterRequest = .limited
        let viewModel = ContactListViewModel(provider: provider)

        await viewModel.requestAccess()

        #expect(viewModel.state == .loaded)
        #expect(viewModel.isLimitedAccess)
    }

    @Test
    func `declining the prompt shows the denied state`() async {
        let provider = MockContactsProvider(status: .notDetermined, contacts: [mom])
        provider.accessResult = .success(false)
        let viewModel = ContactListViewModel(provider: provider)

        await viewModel.requestAccess()

        #expect(viewModel.state == .denied)
        #expect(viewModel.rankedContacts.isEmpty)
    }

    @Test
    func `a failed prompt shows the denied state`() async {
        let provider = MockContactsProvider(status: .notDetermined)
        provider.accessResult = .failure(MockContactsProvider.MockError())
        let viewModel = ContactListViewModel(provider: provider)

        await viewModel.requestAccess()

        #expect(viewModel.state == .denied)
    }

    // MARK: - Loading

    @Test
    func `excluded contacts are counted but never ranked`() async {
        let viewModel = ContactListViewModel(provider: MockContactsProvider(contacts: [mom, sarah, memorial]))

        await viewModel.load()

        #expect(viewModel.rankedContacts.map(\.id) == ["mom", "sarah"])
        #expect(viewModel.excludedCount == 1)
    }

    @Test
    func `the users own card is excluded`() async {
        let own = makeContact(id: "own", first: "Ricky", last: "Witherspoon", phones: ["(312) 555-0199"])
        let me = UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"])
        let viewModel = ContactListViewModel(provider: MockContactsProvider(contacts: [own, sarah]), me: me)

        await viewModel.load()

        #expect(viewModel.rankedContacts.map(\.id) == ["sarah"])
    }

    @Test
    func `a fetch failure shows the failed state and can be retried`() async {
        let provider = MockContactsProvider(contacts: [mom])
        provider.contactsResult = .failure(MockContactsProvider.MockError())
        let viewModel = ContactListViewModel(provider: provider)

        await viewModel.load()
        #expect(viewModel.state == .failed)

        provider.contactsResult = .success([mom])
        await viewModel.load()
        #expect(viewModel.state == .loaded)
        #expect(viewModel.rankedContacts.map(\.id) == ["mom"])
    }

    @Test
    func `loading reports what was found on the own card`() async {
        let own = makeContact(
            id: "own",
            first: "Ricky",
            last: "Witherspoon",
            phones: ["3125550199"],
            relations: [ContactRelation(label: "wife", name: "Sarah Johnson")]
        )
        let me = UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"])
        let viewModel = ContactListViewModel(provider: MockContactsProvider(contacts: [own, sarah]), me: me)

        await viewModel.load()

        #expect(viewModel.ownCardReport.ownCardCount == 1)
        #expect(viewModel.ownCardReport.relations.first?.matchCount == 1)
        #expect(viewModel.rankedContacts.first?.isKin == true)
    }

    @Test
    func `the profile summary says what the own card is searched for`() {
        func summary(_ profile: UserProfile) -> String {
            ContactListViewModel(provider: MockContactsProvider(), me: profile).profileSummary
        }

        #expect(summary(UserProfile(lastName: "")) == "My Details has no phone or email.")
        #expect(summary(UserProfile(lastName: "", phoneNumbers: [" "], emailAddresses: [" "]))
            == "My Details has no phone or email.")
        #expect(summary(UserProfile(lastName: "", phoneNumbers: ["+1 (203) 525-6707"]))
            == "Looking for phone ending 6707")
        #expect(summary(UserProfile(lastName: "", emailAddresses: ["a@example.com"])) == "Looking for 1 email")
        #expect(summary(UserProfile(lastName: "", emailAddresses: ["a@example.com", "b@example.com"]))
            == "Looking for 2 emails")
        #expect(summary(UserProfile(lastName: "", phoneNumbers: ["2035256707"], emailAddresses: ["a@example.com"]))
            == "Looking for phone ending 6707, 1 email")
    }

    // MARK: - Profile

    @Test
    func `the profile defaults to the one saved on the device`() throws {
        let defaults = try makeDefaults()
        UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"]).save(to: defaults)

        let viewModel = ContactListViewModel(provider: MockContactsProvider(), defaults: defaults)

        #expect(viewModel.profile == UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"]))
    }

    @Test
    func `updating the profile ranks the loaded contacts again and saves it`() async throws {
        let defaults = try makeDefaults()
        let own = makeContact(id: "own", first: "Ricky", last: "Witherspoon", phones: ["(312) 555-0199"])
        let viewModel = ContactListViewModel(
            provider: MockContactsProvider(contacts: [own, sarah]), defaults: defaults
        )
        await viewModel.load()
        #expect(viewModel.rankedContacts.map(\.id) == ["sarah", "own"])

        let profile = UserProfile(lastName: "Witherspoon", phoneNumbers: ["3125550199"])
        await viewModel.updateProfile(profile)

        #expect(viewModel.rankedContacts.map(\.id) == ["sarah"])
        #expect(UserProfile.load(from: defaults) == profile)
    }

    @Test
    func `updating the profile before the contacts load only saves it`() async throws {
        let defaults = try makeDefaults()
        let viewModel = ContactListViewModel(provider: MockContactsProvider(contacts: [sarah]), defaults: defaults)

        await viewModel.updateProfile(UserProfile(lastName: "Lee"))

        #expect(viewModel.state == .checkingPermission)
        #expect(viewModel.rankedContacts.isEmpty)
        #expect(viewModel.profile.lastName == "Lee")
    }

    // MARK: - Helpers

    private func makeDefaults() throws -> UserDefaults {
        let name = "ContactListViewModelTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}
