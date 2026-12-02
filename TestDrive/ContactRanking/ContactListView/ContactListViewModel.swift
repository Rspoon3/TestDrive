import Contacts
import Observation

/// Drives the permission flow and holds the ranked contacts, in memory only.
@Observable
final class ContactListViewModel {

    // MARK: - Variables

    /// Where the flow is.
    private(set) var state: ContactListState = .checkingPermission

    /// The contacts that survived the exclusions, in rank order.
    private(set) var rankedContacts: [RankedContact] = []

    /// How many contacts were fetched before the exclusions.
    private(set) var fetchedCount = 0

    /// Whether the user shared only some of their contacts (iOS 18 limited access).
    private(set) var isLimitedAccess = false

    private let provider: any ContactsProviding
    private let ranker: ContactRanker

    /// How many contacts the exclusions dropped.
    var excludedCount: Int {
        fetchedCount - rankedContacts.count
    }

    // MARK: - Initializer

    /// Creates a view model.
    /// - Parameters:
    ///   - provider: Where contacts and permission come from.
    ///   - me: The user's own details, for the own-card exclusion and shared surname boost.
    init(
        provider: any ContactsProviding = SystemContactsProvider(),
        me: UserProfile = UserProfile(lastName: "")
    ) {
        self.provider = provider
        ranker = ContactRanker(me: me)
    }

    // MARK: - Public Helpers

    /// Reads the current permission and loads the contacts when access was already given.
    func start() async {
        switch provider.authorizationStatus() {
        case .authorized:
            await load()
        case .limited:
            isLimitedAccess = true
            await load()
        case .denied, .restricted:
            state = .denied
        default:
            state = .needsPermission
        }
    }

    /// Shows the system permission prompt, then loads the contacts when it is granted.
    func requestAccess() async {
        let granted = (try? await provider.requestAccess()) ?? false
        guard granted else {
            state = .denied
            return
        }

        isLimitedAccess = provider.authorizationStatus() == .limited
        await load()
    }

    /// Fetches the contacts and ranks them off the main thread.
    func load() async {
        state = .loading

        do {
            let contacts = try await provider.fetchContacts()
            let ranker = ranker
            rankedContacts = await Task.detached { ranker.rank(contacts) }.value
            fetchedCount = contacts.count
            state = .loaded
        } catch {
            state = .failed
        }
    }
}
