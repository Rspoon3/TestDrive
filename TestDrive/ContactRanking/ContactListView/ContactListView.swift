import Contacts
import ContactRankingKit
import SwiftUI

/// Asks for contacts permission, then lists the contacts in rank order.
struct ContactListView: View {

    // MARK: - Variables

    @State private var viewModel: ContactListViewModel
    @State private var isShowingMyDetails = false
    @Environment(\.openURL) private var openURL

    // MARK: - Initializer

    /// Creates the view.
    /// - Parameter viewModel: The view model, which defaults to one that reads the real contacts.
    init(viewModel: ContactListViewModel = ContactListViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Contacts")
                .toolbar {
                    Button("My Details", systemImage: "person.crop.circle") {
                        isShowingMyDetails = true
                    }
                }
        }
        .sheet(isPresented: $isShowingMyDetails) {
            MyDetailsView(profile: viewModel.profile) { profile in
                Task { await viewModel.updateProfile(profile) }
            }
        }
        .task {
            await viewModel.start()
        }
    }

    // MARK: - Private Views

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .checkingPermission:
            Color.clear
        case .needsPermission:
            PermissionExplanation
        case .denied:
            DeniedView
        case .loading:
            ProgressView("Ranking contacts…")
        case .loaded:
            RankedList
        case .failed:
            ContentUnavailableView {
                Label("Couldn't load contacts", systemImage: "exclamationmark.triangle")
            } actions: {
                Button("Try Again") {
                    Task { await viewModel.load() }
                }
            }
        }
    }

    private var PermissionExplanation: some View {
        ContentUnavailableView {
            Label("Find people to invite", systemImage: "person.2")
        } description: {
            Text(
                "We'll look through your contacts on this device to suggest people you may know. "
                    + "Nothing is selected for you, and your contacts are never saved or uploaded."
            )
        } actions: {
            Button("Continue") {
                Task { await viewModel.requestAccess() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var DeniedView: some View {
        ContentUnavailableView {
            Label("Contacts access is off", systemImage: "person.crop.circle.badge.xmark")
        } description: {
            Text("Turn on Contacts in Settings to see suggestions, or invite people another way.")
        } actions: {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
        }
    }

    private var RankedList: some View {
        List {
            OwnCardSection

            Section {
                ForEach(viewModel.rankedContacts) { ranked in
                    ContactRow(ranked: ranked)
                }
            } header: {
                Text(summary)
            } footer: {
                if viewModel.isLimitedAccess {
                    Text("You shared only some of your contacts with this app.")
                }
            }
        }
        .overlay {
            if viewModel.rankedContacts.isEmpty {
                ContentUnavailableView("No suggestions", systemImage: "person.slash")
            }
        }
    }

    private var OwnCardSection: some View {
        Section {
            if viewModel.ownCardReport.ownCardCount == 0 {
                Text("Own card not found. \(viewModel.profileSummary)")
            } else if viewModel.ownCardReport.relations.isEmpty {
                Text("Own card found, but it has no related names.")
            } else {
                ForEach(viewModel.ownCardReport.relations) { relation in
                    VStack(alignment: .leading) {
                        Text("\(relation.label): \(relation.name)")
                        Text(relationDetail(relation))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Own card")
        }
    }

    private func ContactRow(ranked: RankedContact) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(ranked.contact.fullName)
                Text(subtitle(for: ranked.contact))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(reasons(for: ranked))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if ranked.isKin {
                Text("Kin")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.tint.opacity(0.2), in: .capsule)
            }

            Text(ranked.score, format: .number)
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Private Helpers

    private var summary: String {
        "\(viewModel.rankedContacts.count) suggested · \(viewModel.excludedCount) hidden"
    }

    private func relationDetail(_ relation: OwnCardReport.Relation) -> String {
        let label = relation.isFamilyLabel ? "Family label" : "Not a family label"
        return "\(label) · matches \(relation.matchCount) contact\(relation.matchCount == 1 ? "" : "s")"
    }

    /// The rules that gave the contact its score, such as "Photo +10 · Business −40".
    private func reasons(for ranked: RankedContact) -> String {
        ranked.components.isEmpty ? "No rules applied" : ranked.components.map(\.summary).joined(separator: " · ")
    }

    private func subtitle(for contact: Contact) -> String {
        contact.formattedPhoneNumbers.first ?? contact.emailAddresses.first ?? ""
    }
}

// MARK: - Preview

#Preview {
    ContactListView(viewModel: ContactListViewModel(provider: PreviewContactsProvider()))
}

private struct PreviewContactsProvider: ContactsProviding {
    func authorizationStatus() -> CNAuthorizationStatus { .authorized }
    func requestAccess() async throws -> Bool { true }

    func fetchContacts() async throws -> [Contact] {
        [
            Contact(contactId: "1", firstName: "Mom", lastName: "", phoneNumbers: ["3125550101"], phoneLabels: ["mobile"]),
            Contact(contactId: "2", firstName: "Sarah", lastName: "Johnson", phoneNumbers: ["3125550102"], hasPhoto: true),
            Contact(contactId: "3", firstName: "Joe", lastName: "Plumber", phoneNumbers: ["3125550103"]),
        ]
    }
}
