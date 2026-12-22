import SwiftUI
import Testing
@testable import TestDrive

struct TestDriveTests {
    @Test func mapsEightStagesToFourStones() {
        for level in 1..<12 {
            for (offset, stone) in [0, 0, 1, 1, 2, 2, 3, 4].enumerated() {
                let progress = MapProgress(level: level, stage: offset + 1)
                #expect(progress.level == level)
                #expect(progress.stone == stone)
            }
        }
    }

    @Test func clampsProgressAtBothEnds() {
        #expect(MapProgress(level: 0, stage: -1).id == 0)
        #expect(MapProgress(node: -1).id == 0)
        #expect(MapProgress(level: 12, stage: 8).id == 55)
        #expect(MapProgress(level: 13).isLast)
        #expect(MapProgress(node: 56).isLast)
    }

    @Test func canRewindAcrossMilestones() {
        let scout = MapProgress(level: 4)
        let previous = MapProgress(node: scout.id - 1)
        #expect(previous == MapProgress(level: 3, stage: 8))
        #expect(MapProgress(node: previous.id + 1) == scout)
    }

    @MainActor @Test func everyStopIsOnTheTrail() {
        #expect(Trail.points.count == MapProgress.stops.count)
        #expect(MapProgress.milestones.count == 12)
        for stop in MapProgress.stops {
            let point = Trail.points[stop.id]
            #expect(Trail.path(to: CGFloat(stop.id)).currentPoint == point)
            #expect(CGRect(origin: .zero, size: Trail.size).insetBy(dx: 22, dy: 22).contains(point))
        }
    }

    @MainActor @Test func animatedPathStaysContinuousAtEachStop() throws {
        for i in 1..<Trail.points.count {
            let before = try #require(Trail.path(to: CGFloat(i) - 0.001).currentPoint)
            let after = try #require(Trail.path(to: CGFloat(i) + 0.001).currentPoint)
            #expect(hypot(after.x - before.x, after.y - before.y) < 0.25)
        }
    }
}
