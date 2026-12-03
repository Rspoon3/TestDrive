import ContactRankingKit
import Foundation

/// Text helpers for the tables the commands print.
enum Output {

    static func pad(_ text: String, _ width: Int, alignRight: Bool = false) -> String {
        let clipped = text.count > width ? String(text.prefix(width - 1)) + "\u{2026}" : text
        let padding = String(repeating: " ", count: max(0, width - clipped.count))
        return alignRight ? padding + clipped : clipped + padding
    }

    /// The name shown for a contact, or its initials and a short id when redacted.
    static func name(of contact: Contact, redacted: Bool) -> String {
        guard redacted else {
            if contact.firstName.isEmpty, contact.lastName.isEmpty, !contact.organizationName.isEmpty {
                return contact.organizationName
            }
            return contact.fullName.isEmpty ? "(no name)" : contact.fullName
        }

        let initials = [contact.firstName, contact.lastName]
            .compactMap { $0.first.map { "\($0)." } }
            .joined(separator: " ")
        return "\(initials.isEmpty ? "?" : initials) #\(contact.id.prefix(4))"
    }

    static func rules(_ components: [ScoreComponent]) -> String {
        components.isEmpty ? "-" : components.map(\.summary).joined(separator: " \u{00B7} ")
    }

    static func printJSON<Value: Encodable>(_ value: Value) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(decoding: try encoder.encode(value), as: UTF8.self))
    }

    static func fail(_ message: String) -> Never {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        exit(1)
    }
}
