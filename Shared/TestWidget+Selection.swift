import Foundation

/// How the single configurable widget tells the archive hook which ``TestWidget`` the person chose.
///
/// The shell widget renders nothing except `.widgetURL(deepLink)`. WidgetKit stores that URL as plain text inside the
/// template archive it hands to the hook, so the hook can read the choice straight back out of it.
nonisolated extension TestWidget {

    /// The widget shown before anything is chosen, and whenever a choice can't be read.
    static var featured: TestWidget { allCases[0] }

    /// Finds the widget a shell widget asked for inside the template archive WidgetKit produced.
    ///
    /// The archive is a binary container, so this searches the raw bytes for a widget deep link instead of parsing it.
    /// Names are matched longest first and by exact name, so a shorter name (`splitFlap`) never claims a longer one
    /// (`splitFlapMetal`) and a stray format byte after the URL can't break the match.
    /// - Parameter data: The template archive bytes.
    /// - Returns: `nil` if no known widget link is present.
    init?(templateArchive data: Data) {
        let prefix = Data("\(Self.urlScheme)://widget/".utf8)
        let candidates = Self.allCases.sorted { $0.rawValue.utf8.count > $1.rawValue.utf8.count }

        var searchRange = data.startIndex..<data.endIndex
        while let hit = data.range(of: prefix, in: searchRange) {
            let tail = data[hit.upperBound...]
            if let match = candidates.first(where: { tail.starts(with: $0.rawValue.utf8) }) {
                self = match
                return
            }
            searchRange = hit.upperBound..<data.endIndex
        }
        return nil
    }
}
