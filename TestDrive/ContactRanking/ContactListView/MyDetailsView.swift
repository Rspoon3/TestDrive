import ContactRankingKit
import SwiftUI

/// Edits the user's own details, which find their own card and the family it lists.
struct MyDetailsView: View {

    // MARK: - Variables

    @Environment(\.dismiss) private var dismiss
    @State private var lastName: String
    @State private var phoneNumber: String
    @State private var emailAddress: String

    private let onSave: (UserProfile) -> Void

    // MARK: - Initializer

    /// Creates the view.
    /// - Parameters:
    ///   - profile: The details to start with.
    ///   - onSave: Called with the new details when the user taps Done.
    init(profile: UserProfile, onSave: @escaping (UserProfile) -> Void) {
        _lastName = State(initialValue: profile.lastName)
        _phoneNumber = State(initialValue: profile.phoneNumbers.first ?? "")
        _emailAddress = State(initialValue: profile.emailAddresses.first ?? "")
        self.onSave = onSave
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Last name", text: $lastName)
                        .textContentType(.familyName)
                    TextField("Phone number", text: $phoneNumber)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                    TextField("Email", text: $emailAddress)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                } footer: {
                    Text(
                        "Use the phone number or email on your own contact card. That card is hidden from the list, "
                            + "and the family in its Related Names are marked as kin. Saved on this device only."
                    )
                }
            }
            .navigationTitle("My Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave(profile)
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Private Helpers

    private var profile: UserProfile {
        UserProfile(
            lastName: lastName.trimmingCharacters(in: .whitespacesAndNewlines),
            phoneNumbers: phoneNumber.isEmpty ? [] : [phoneNumber],
            emailAddresses: emailAddress.isEmpty ? [] : [emailAddress]
        )
    }
}

// MARK: - Preview

#Preview {
    MyDetailsView(profile: UserProfile(lastName: "Witherspoon")) { _ in }
}
