/// A related name on a contact card, such as "sister: Jane Smith".
nonisolated struct ContactRelation: Sendable, Equatable {

    /// The raw label, either a system one like `_$!<Sister>!$_` or text the user typed, if there is one.
    let label: String?

    /// The related person's name.
    let name: String
}
