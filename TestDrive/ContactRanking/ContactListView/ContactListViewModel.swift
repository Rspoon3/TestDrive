import Contacts
import ContactRankingKit
import Observation

/// Drives the permission flow and holds the ranked contacts, in memory only.
@Observable
final class ContactListViewModel {

    // MARK: - Variables

    /// Where the flow is.
    private(set) var state: ContactListState = .checkingPermission

    /// The contacts that survived the exclusions, in rank order.
    private(set) var rankedContacts: [RankedContact] = []

    /// What was found on the user's own card, which explains why a related family member is or isn't kin.
    private(set) var ownCardReport = OwnCardReport.empty

    /// How many contacts were fetched before the exclusions.
    private(set) var fetchedCount = 0

    /// Whether the user shared only some of their contacts (iOS 18 limited access).
    private(set) var isLimitedAccess = false

    /// The user's own details, which find their own card and its related family.
    private(set) var profile: UserProfile

    private let provider: any ContactsProviding
    private let wordLists: ContactWordLists
    private let defaults: UserDefaults
    private var fetchedContacts: [Contact] = []

    /// How many contacts the exclusions dropped.
    var excludedCount: Int {
        fetchedCount - rankedContacts.count
    }

    /// What the own card is searched for, such as "Looking for phone ending 6707, 1 email".
    var profileSummary: String {
        let phones = profile.phoneNumbers
            .map { String(PhoneNumberRules.digits(in: $0).suffix(4)) }
            .filter { !$0.isEmpty }
            .map { "phone ending \($0)" }
        let emailCount = profile.emailAddresses
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .count
        let emails = emailCount == 0 ? [] : ["\(emailCount) email\(emailCount == 1 ? "" : "s")"]

        let parts = phones + emails
        return parts.isEmpty ? "My Details has no phone or email." : "Looking for " + parts.joined(separator: ", ")
    }

    // MARK: - Initializer

    /// Creates a view model.
    /// - Parameters:
    ///   - provider: Where contacts and permission come from.
    ///   - me: The user's own details, which default to the ones saved on this device.
    ///   - wordLists: The word lists to rank with, which default to the user's preferred languages.
    ///   - defaults: Where the user's details are saved.
    init(
        provider: any ContactsProviding = SystemContactsProvider(),
        me: UserProfile? = nil,
        wordLists: ContactWordLists = .current,
        defaults: UserDefaults = .standard
    ) {
        self.provider = provider
        self.wordLists = wordLists
        self.defaults = defaults
        profile = me ?? .load(from: defaults)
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
            fetchedContacts = contacts
            fetchedCount = contacts.count
            await rank()
            state = .loaded
        } catch {
            state = .failed
        }
    }

    /// Saves the user's details and ranks the contacts again with them.
    func updateProfile(_ profile: UserProfile) async {
        self.profile = profile
        profile.save(to: defaults)

        if state == .loaded {
            await rank()
        }
    }

    // MARK: - Private Helpers

    /// Ranks the fetched contacts off the main thread.
    private func rank() async {
        let ranker = ContactRanker(me: profile, wordLists: wordLists)
        let contacts = fetchedContacts
        let result = await Task.detached { (ranker.rank(contacts), ranker.ownCardReport(in: contacts)) }.value
        rankedContacts = result.0
        ownCardReport = result.1
    }
}
