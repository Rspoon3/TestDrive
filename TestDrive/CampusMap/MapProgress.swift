/// A visible stop on the BaseCampus trail. Each level starts at a milestone
/// followed by four stones, except for Icon, which ends the trail.
nonisolated struct MapProgress: Equatable, Identifiable {
    static let titles = [
        "Seeker", "Explorer", "Dreamer", "Scout", "Pioneer", "Rover",
        "Sherpa", "Expert Traveler", "Pathfinder", "Wayfarer", "Trailblazer", "Icon"
    ]
    private static let stoneStages = [3, 5, 7, 8]
    private static let stopsPerLevel = stoneStages.count + 1
    static let lastNode = (titles.count - 1) * stopsPerLevel
    static let stops = (0...lastNode).map(MapProgress.init(node:))
    static let milestones = stops.filter(\.isMilestone)

    let id: Int
    var level: Int { id / Self.stopsPerLevel + 1 }
    var title: String { Self.titles[level - 1] }
    var stone: Int { id % Self.stopsPerLevel }
    var isMilestone: Bool { stone == 0 }
    var isLast: Bool { id == Self.lastNode }

    init(node: Int) {
        id = min(max(node, 0), Self.lastNode)
    }

    /// Matches the original map's four fill thresholds within the eight
    /// stages provided by BaseCampus. No XP curve is needed on the client.
    init(level: Int, stage: Int = 1) {
        let level = min(max(1, level), Self.titles.count)
        let stone = Self.stoneStages.count { stage >= $0 }
        self.init(node: (level - 1) * Self.stopsPerLevel + stone)
    }
}
