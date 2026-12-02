import Contacts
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
}
