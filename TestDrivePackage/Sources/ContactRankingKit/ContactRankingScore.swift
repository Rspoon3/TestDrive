/// The point values for each boost and penalty, so tuning the weights never touches the logic.
nonisolated enum ContactRankingScore {

    // MARK: - Boosts

    /// A kin word in the name or nickname.
    static let kinWord = 50

    /// Has a photo.
    static let hasPhoto = 10

    /// Has a birthday.
    static let hasBirthday = 10

    /// Has a mobile or iPhone number.
    static let hasMobileNumber = 10

    /// Same last name as the user.
    static let sameLastName = 10

    // MARK: - Penalties

    /// A business word or role-based email.
    static let businessSignal = -40

    /// No last name, or a one-letter last name.
    static let thinName = -10

    /// A context tag such as "Mike from gym" or "Dana (work)".
    static let contextTag = -10
}
