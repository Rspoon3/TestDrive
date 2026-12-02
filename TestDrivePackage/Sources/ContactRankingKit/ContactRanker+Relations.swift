import Foundation

nonisolated extension ContactRanker {

    /// Describes the user's own card and how each of its related names matched the other contacts.
    public func ownCardReport(in contacts: [Contact]) -> OwnCardReport {
        let ownCards = contacts.filter(isOwnCard)
        let others = contacts.filter { !isOwnCard($0) }

        let relations = ownCards.flatMap(\.relations).enumerated().map { index, relation in
            let nameMatcher = KinRelations(relatedNames: [relation.name])

            return OwnCardReport.Relation(
                id: index,
                label: Self.readableLabel(relation.label),
                name: relation.name,
                isFamilyLabel: wordLists.isKinRelationLabel(relation.label),
                matchCount: others.filter(nameMatcher.matches).count
            )
        }

        return OwnCardReport(ownCardCount: ownCards.count, relations: relations)
    }

    /// The label without the system's `_$!<` and `>!$_` wrapping and with camel case spaced, or "No label".
    public static func readableLabel(_ label: String?) -> String {
        guard let label else {
            return "No label"
        }

        let readable = label
            .replacingOccurrences(of: "_$!<", with: "")
            .replacingOccurrences(of: ">!$_", with: "")
        return readable.isEmpty ? "No label" : ContactWordLists.spacingCamelCase(in: readable)
    }
}
