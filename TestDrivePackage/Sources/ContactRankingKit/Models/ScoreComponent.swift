/// One boost or penalty that applied to a contact.
public nonisolated enum ScoreComponent: String, Sendable, CaseIterable {
    case kinWord
    case photo
    case birthday
    case mobileNumber
    case sameLastName
    case businessSignal
    case thinName
    case contextTag

    /// The points this component adds, which is negative for a penalty.
    public var points: Int {
        switch self {
        case .kinWord: ContactRankingScore.kinWord
        case .photo: ContactRankingScore.hasPhoto
        case .birthday: ContactRankingScore.hasBirthday
        case .mobileNumber: ContactRankingScore.hasMobileNumber
        case .sameLastName: ContactRankingScore.sameLastName
        case .businessSignal: ContactRankingScore.businessSignal
        case .thinName: ContactRankingScore.thinName
        case .contextTag: ContactRankingScore.contextTag
        }
    }

    /// A short name for the rule.
    public var title: String {
        switch self {
        case .kinWord: "Kin"
        case .photo: "Photo"
        case .birthday: "Birthday"
        case .mobileNumber: "Mobile"
        case .sameLastName: "Same surname"
        case .businessSignal: "Business"
        case .thinName: "Thin name"
        case .contextTag: "Context tag"
        }
    }

    /// The title with its signed points, such as "Business −40".
    public var summary: String {
        let sign = points < 0 ? "\u{2212}" : "+"
        return "\(title) \(sign)\(abs(points))"
    }
}
