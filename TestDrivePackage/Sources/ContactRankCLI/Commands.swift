import ContactRankingKit
import Contacts
import Foundation

/// The commands, each taking a loaded source and printing a result.
enum Commands {

    // MARK: - rank

    private struct RankedRow: Encodable {
        let position: Int
        let id: String
        let name: String
        let score: Int
        let kin: Bool
        let components: [String]
    }

    private struct ExcludedRow: Encodable {
        let id: String
        let name: String
        let reason: String
    }

    private struct RankOutput: Encodable {
        let ranked: [RankedRow]
        let excluded: [ExcludedRow]
    }

    /// Prints the contacts in rank order with the rules behind each score.
    static func rank(_ source: Source, arguments: Arguments) throws {
        let redacted = arguments.has("redact")
        let ranked = source.ranker.rank(source.contacts)
        let excluded = source.ranker.evaluate(source.contacts).compactMap { evaluation -> (Contact, ExclusionReason)? in
            if case .excluded(let contact, let reason) = evaluation { return (contact, reason) }
            return nil
        }
        let limit = arguments.value("limit").flatMap(Int.init) ?? ranked.count

        if arguments.has("json") {
            try Output.printJSON(RankOutput(
                ranked: ranked.prefix(limit).enumerated().map { index, item in
                    RankedRow(
                        position: index + 1,
                        id: item.id,
                        name: Output.name(of: item.contact, redacted: redacted),
                        score: item.score,
                        kin: item.isKin,
                        components: item.components.map(\.rawValue)
                    )
                },
                excluded: excluded.map {
                    ExcludedRow(id: $0.id, name: Output.name(of: $0, redacted: redacted), reason: $1.rawValue)
                }
            ))
            return
        }

        print("\(ranked.count) ranked, \(excluded.count) excluded, \(source.contacts.count) total\n")
        print("\(Output.pad("#", 4))\(Output.pad("score", 6, alignRight: true))  \(Output.pad("name", 30)) rules")
        for (index, item) in ranked.prefix(limit).enumerated() {
            let name = Output.name(of: item.contact, redacted: redacted)
            print(
                "\(Output.pad(String(index + 1), 4))\(Output.pad(String(item.score), 6, alignRight: true))  "
                    + "\(Output.pad(name, 30)) \(Output.rules(item.components))"
            )
        }

        if arguments.has("excluded"), !excluded.isEmpty {
            print("\nExcluded")
            for (contact, reason) in excluded {
                print("    \(Output.pad(Output.name(of: contact, redacted: redacted), 30)) \(reason.rawValue)")
            }
        }
    }

    // MARK: - explain

    /// Prints everything the ranking knows about one contact and why it was kept or dropped.
    static func explain(_ source: Source, query: String, arguments: Arguments) {
        let redacted = arguments.has("redact")
        let lowercased = query.lowercased()
        let matches = source.contacts.filter {
            $0.id == query || $0.fullName.lowercased().contains(lowercased)
        }

        guard !matches.isEmpty else {
            Output.fail("No contact matches \"\(query)\".")
        }

        let evaluations = source.ranker.evaluate(source.contacts)
        let order = source.ranker.rank(source.contacts).map(\.id)

        for contact in matches {
            print(Output.name(of: contact, redacted: redacted))
            print("  id: \(contact.id)")
            if !redacted { print("  fields: first=\"\(contact.firstName)\" last=\"\(contact.lastName)\"") }
            if !contact.organizationName.isEmpty || contact.isOrganization {
                print("  organization: \(contact.organizationName)\(contact.isOrganization ? " (organization card)" : "")")
            }
            if !contact.nickname.isEmpty { print("  nickname: \(contact.nickname)") }
            for (index, number) in contact.formattedPhoneNumbers.enumerated() {
                let label = contact.phoneLabels.indices.contains(index) ? contact.phoneLabels[index] : nil
                print("  phone: \(redacted ? "***" : number) (\(ContactRanker.readableLabel(label)))")
            }
            print("  emails: \(contact.emailAddresses.count), photo: \(contact.hasPhoto), birthday: \(contact.birthday != nil)")
            for relation in contact.relations {
                print("  relation: \(ContactRanker.readableLabel(relation.label)) \u{2192} \(relation.name)")
            }

            switch evaluations.first(where: { $0.contact.id == contact.id }) {
            case .excluded(_, let reason)?:
                print("  result: EXCLUDED \u{2014} \(reason.rawValue): \(describe(reason))")
            case .ranked(let ranked)?:
                let position = (order.firstIndex(of: ranked.id) ?? 0) + 1
                print("  result: ranked #\(position) of \(order.count), score \(ranked.score)\(ranked.isKin ? ", kin" : "")")
                for component in ranked.components {
                    print("    \(component.summary)")
                }
                if ranked.components.isEmpty { print("    no rules applied") }
            case nil:
                break
            }
            print()
        }
    }

    private static func describe(_ reason: ExclusionReason) -> String {
        switch reason {
        case .noWayToReach: "no phone number with digits and no email"
        case .businessCard: "an organization card, or no given or family name"
        case .ownCard: "a phone or email matches the user's own"
        case .nameIsOnlyNumber: "the name is only digits and punctuation"
        case .onlyUnusableNumbers: "no email, and every number is toll-free, too short, or a fax"
        case .memorialOrNegativeLabel: "a memorial or negative word or emoji in the name or nickname"
        }
    }

    // MARK: - check

    /// Runs a fixture's expectations and returns whether they all held.
    static func check(_ source: Source, path: String) -> Bool {
        guard let fixture = source.fixture else {
            Output.fail("check needs a fixture file.")
        }

        let failures = FixtureChecker(ranker: source.ranker).failures(in: fixture)
        let expectations = fixture.contacts.filter { $0.expect != nil }.count

        if failures.isEmpty {
            print("PASS \(path) (\(expectations) expectations)")
            return true
        }

        print("FAIL \(path)")
        for failure in failures {
            print("  \(failure.contactID): \(failure.message)")
        }
        return false
    }

    // MARK: - audit

    /// Prints results that are probably wrong. Returns whether there were no warnings.
    static func audit(_ source: Source, label: String, arguments: Arguments) -> Bool {
        let redacted = arguments.has("redact")
        let findings = ContactAuditor(ranker: source.ranker, profile: source.profile).audit(source.contacts)
        let warnings = findings.filter { $0.severity == .warning }.count

        print("\(label): \(warnings) warnings, \(findings.count - warnings) notes")
        for finding in findings {
            let name = redacted && finding.contactID != "own-card"
                ? Output.name(of: source.contacts.first { $0.id == finding.contactID } ?? Contact(contactId: "", firstName: "", lastName: ""), redacted: true)
                : finding.name
            print("  [\(finding.severity.rawValue)] \(name): \(finding.message)")
        }
        return warnings == 0
    }
}

// MARK: - Fixing names

extension Commands {

    /// Lists contacts with a whole name in the first name field, or splits the ones named by `--ids` after a backup.
    static func fixNames(arguments: Arguments) async throws {
        guard try await CNContactStore().requestAccess(for: .contacts) else {
            Output.fail("Contacts access was denied.")
        }

        let candidates = try NameFixer.candidates()
        guard let ids = arguments.list("ids") else {
            for candidate in candidates {
                let contact = candidate.contact
                let proposal = candidate.proposal.map { "\u{2192} \($0.text)" } ?? "\u{2192} (needs a person)"
                print("\(contact.identifier)  \"\(contact.givenName)\"  \(proposal)")
            }
            print("\n\(candidates.count) contacts. Nothing was changed.")
            return
        }

        guard let backup = arguments.value("backup") else {
            Output.fail("--ids needs --backup <file.vcf>, so the address book is saved first.")
        }
        let backedUp = try NameFixer.backUp(to: backup)
        print("Backed up \(backedUp) contacts to \(backup)")

        let saved = try NameFixer.apply(to: Set(ids), candidates: candidates, asOrganization: arguments.has("organization"))
        print("Updated \(saved) contacts.")
    }
}
