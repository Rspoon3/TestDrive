import Foundation

/// Runs a fixture's expectations against the ranking.
public nonisolated struct FixtureChecker: Sendable {

    /// One expectation that did not hold.
    public struct Failure: Sendable, Equatable {
        public let contactID: String
        public let message: String
    }

    private let ranker: ContactRanker

    /// Creates a checker.
    public init(ranker: ContactRanker) {
        self.ranker = ranker
    }

    /// Every expectation in the fixture that did not hold.
    public func failures(in fixture: ContactFixture) -> [Failure] {
        let evaluations = ranker.evaluate(fixture.models)
        let order = ranker.rank(fixture.models).map(\.id)
        let evaluationByID = Dictionary(evaluations.map { ($0.contact.id, $0) }, uniquingKeysWith: { first, _ in first })

        return fixture.contacts.flatMap { entry -> [Failure] in
            guard let expect = entry.expect, let evaluation = evaluationByID[entry.id] else {
                return []
            }
            return check(entry.id, expect, evaluation, order: order)
        }
    }

    // MARK: - Private Helpers

    private func check(
        _ id: String,
        _ expect: ContactFixture.Expectation,
        _ evaluation: ContactEvaluation,
        order: [String]
    ) -> [Failure] {
        var messages = [String]()

        switch (evaluation, expect.excluded) {
        case (.excluded(_, let reason), let expected?) where reason.rawValue != expected:
            messages.append("excluded as \(reason.rawValue), expected \(expected)")
        case (.excluded(_, let reason), nil):
            messages.append("excluded as \(reason.rawValue), expected it to be ranked")
        case (.ranked, let expected?):
            messages.append("ranked, expected it to be excluded as \(expected)")
        default:
            break
        }

        if let ranked = evaluation.ranked {
            if let kin = expect.kin, ranked.isKin != kin {
                messages.append("kin is \(ranked.isKin), expected \(kin)")
            }
            if let score = expect.score, ranked.score != score {
                messages.append("score is \(ranked.score), expected \(score)")
            }
            if let components = expect.components, ranked.components.map(\.rawValue) != components {
                messages.append("components are \(ranked.components.map(\.rawValue)), expected \(components)")
            }
            for other in expect.outranks ?? [] where !outranks(id, other, in: order) {
                messages.append("does not outrank \(other)")
            }
        }

        return messages.map { Failure(contactID: id, message: $0) }
    }

    private func outranks(_ id: String, _ other: String, in order: [String]) -> Bool {
        guard let index = order.firstIndex(of: id) else {
            return false
        }
        guard let otherIndex = order.firstIndex(of: other) else {
            return true
        }
        return index < otherIndex
    }
}
