import Foundation

/// A small command-line parser: positional values plus `--flag` and `--option value`.
struct Arguments {

    private(set) var positional = [String]()
    private var options = [String: String]()
    private var flags = Set<String>()

    /// Names of options that take a value.
    private static let valueOptions: Set<String> = ["lang", "me-last", "me-phone", "me-email", "limit", "ids", "backup"]

    init(_ arguments: [String]) {
        var iterator = arguments.makeIterator()

        while let argument = iterator.next() {
            guard argument.hasPrefix("--") else {
                positional.append(argument)
                continue
            }

            let name = String(argument.dropFirst(2))
            if Self.valueOptions.contains(name), let value = iterator.next() {
                options[name] = value
            } else {
                flags.insert(name)
            }
        }
    }

    func has(_ flag: String) -> Bool {
        flags.contains(flag)
    }

    func value(_ option: String) -> String? {
        options[option]
    }

    /// The comma-separated values of an option, such as `--lang es,fr`.
    func list(_ option: String) -> [String]? {
        options[option]?.split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
    }
}
