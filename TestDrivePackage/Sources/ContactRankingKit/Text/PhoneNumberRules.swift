import Foundation

/// Phone number checks the heuristic needs, kept simple on purpose (no region parsing).
public nonisolated enum PhoneNumberRules {

    /// The toll-free area codes.
    static let tollFreeAreaCodes: Set<String> = ["800", "833", "844", "855", "866", "877", "888"]

    /// The most digits a number can have before it is "too short to use".
    static let shortNumberLimit = 6

    /// The digits only, so "+1 (312) 546-8790" becomes "13125468790".
    public static func digits(in number: String) -> String {
        number.filter(\.isWholeNumber)
    }

    /// The last 10 digits, so the same number with and without a country code compares equal.
    static func matchKey(for number: String) -> String {
        String(digits(in: number).suffix(10))
    }

    /// Whether the number is toll-free, such as 1-800-555-0100.
    static func isTollFree(_ number: String) -> Bool {
        var digits = digits(in: number)
        if digits.count == 11, digits.hasPrefix("1") {
            digits.removeFirst()
        }
        return digits.count == 10 && tollFreeAreaCodes.contains(String(digits.prefix(3)))
    }

    /// Whether the label is a fax label, including the system's "_$!<HomeFax>!$_" form.
    static func isFax(label: String?) -> Bool {
        normalized(label: label).contains("fax")
    }

    /// Whether the label is mobile or iPhone, including the system's "_$!<Mobile>!$_" form.
    static func isMobile(label: String?) -> Bool {
        let label = normalized(label: label)
        return label.contains("mobile") || label.contains("iphone")
    }

    /// Whether the number could reach a person: not toll-free, more than six digits, and not a fax.
    static func isUsable(_ number: String, label: String?) -> Bool {
        digits(in: number).count > shortNumberLimit && !isTollFree(number) && !isFax(label: label)
    }

    private static func normalized(label: String?) -> String {
        (label ?? "")
            .replacingOccurrences(of: "_$!<", with: "")
            .replacingOccurrences(of: ">!$_", with: "")
            .lowercased()
    }
}
