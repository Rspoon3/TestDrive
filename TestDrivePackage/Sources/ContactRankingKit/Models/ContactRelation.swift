/// A related name on a contact card, such as "sister: Jane Smith".
public nonisolated struct ContactRelation: Sendable, Equatable {

    /// The raw label, either a system one like `_$!<Sister>!$_` or text the user typed, if there is one.
    public let label: String?

    /// The related person's name.
    public let name: String

    /// Creates a relation.
    public init(label: String?, name: String) {
        self.label = label
        self.name = name
    }
}
