import ContactRankingKit
import Foundation

@main
struct ContactRankCLI {

    static func main() async {
        var arguments = CommandLine.arguments.dropFirst().map { $0 }
        guard !arguments.isEmpty else {
            print(usage)
            return
        }

        let command = arguments.removeFirst()
        let parsed = Arguments(arguments)

        do {
            switch command {
            case "rank":
                try Commands.rank(try source(parsed), arguments: parsed)
            case "explain":
                guard parsed.positional.count >= 2 else { Output.fail("usage: contact-rank explain <fixture> <id or name>") }
                let source = try Source.fixture(at: parsed.positional[0], arguments: parsed)
                Commands.explain(source, query: parsed.positional[1...].joined(separator: " "), arguments: parsed)
            case "check":
                try runOnEach(parsed) { Commands.check($0, path: $1) }
            case "audit":
                try runOnEach(parsed) { Commands.audit($0, label: $1, arguments: parsed) }
            case "address-book":
                let source = try await Source.addressBook(arguments: parsed)
                if parsed.has("audit") {
                    _ = Commands.audit(source, label: "address book", arguments: parsed)
                } else if let query = parsed.positional.first {
                    Commands.explain(source, query: query, arguments: parsed)
                } else {
                    try Commands.rank(source, arguments: parsed)
                }
            case "fix-names":
                try await Commands.fixNames(arguments: parsed)
            case "help", "--help", "-h":
                print(usage)
            default:
                Output.fail("Unknown command \"\(command)\".\n\n\(usage)")
            }
        } catch {
            Output.fail("error: \(error)")
        }
    }

    /// The fixture named by the first positional argument.
    private static func source(_ arguments: Arguments) throws -> Source {
        guard let path = arguments.positional.first else {
            Output.fail("Give a fixture file.\n\n\(usage)")
        }
        return try Source.fixture(at: path, arguments: arguments)
    }

    /// Runs a command on every fixture given, exiting non-zero when any reports a problem.
    private static func runOnEach(_ arguments: Arguments, _ run: (Source, String) -> Bool) throws {
        guard !arguments.positional.isEmpty else {
            Output.fail("Give at least one fixture file.\n\n\(usage)")
        }

        var allClear = true
        for path in arguments.positional {
            let passed = run(try Source.fixture(at: path, arguments: arguments), path)
            allClear = allClear && passed
        }
        if !allClear { exit(1) }
    }

    private static let usage = """
    contact-rank \u{2014} run the contact-sync ranking on fixtures or this Mac's address book

    USAGE
      contact-rank rank <fixture.json> [--excluded] [--json] [--limit N]
      contact-rank explain <fixture.json> <id or name>
      contact-rank check <fixture.json>...        exit 1 if any expectation fails
      contact-rank audit <fixture.json>...        exit 1 if any warning is found
      contact-rank address-book [name]            rank, or explain one contact
      contact-rank address-book --audit
      contact-rank fix-names                      list contacts with a whole name in the first name field
      contact-rank fix-names --backup <file.vcf> --ids <id,id>   back up, then split those contacts

    OPTIONS
      --lang es,fr         languages in addition to English (fixtures default to their own)
      --me-last <name>     the user's last name
      --me-phone <number>  the user's phone, to find their own card
      --me-email <email>   the user's email, to find their own card
      --redact             show initials and short ids instead of names
    """
}
