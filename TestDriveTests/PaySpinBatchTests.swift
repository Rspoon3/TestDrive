import Testing
@testable import TestDrive

@MainActor
struct PaySpinBatchTests {
    @Test func displaysOnlyAchievableTotalsForUnequalSpins() throws {
        let spins = [[50, 10, 20, 10], [0], [8, 3]]
        let batch = try #require(PaySpinBatch(spins: spins, winningIndices: [2, 0, 1]))
        #expect(batch.count == 3)
        #expect(batch.range == 13...58)
        #expect(batch.tiles.count == 15)
        #expect(batch.tiles[13] == 13)
        #expect(batch.tiles[1] == 58)
        #expect(Set(batch.tiles).isSubset(of: [13, 18, 23, 28, 53, 58]))
        #expect(batch.tiles == PaySpinBatch(spins: spins)?.tiles)

        let draw = batch.draw()
        #expect(draw.awards == [20, 0, 3])
        #expect(draw.tiles[draw.winningIndex] == 23)
    }

    @Test func maximumLandsOnGoldEvenWithDuplicates() throws {
        let batch = try #require(PaySpinBatch(spins: [[5, 5, 2], [10, 10]], winningIndices: [1, 0]))
        let draw = batch.draw()
        #expect(draw.awards == [5, 10])
        #expect(draw.winningIndex == 1)
        #expect(draw.tiles == batch.tiles)
    }

    @Test func missingTotalChangesOnlyAnOffscreenTile() throws {
        let spins = [Array(0...100), [500]]
        let batch = try #require(PaySpinBatch(spins: spins, winningIndices: [1, 0]))
        #expect(!batch.tiles.contains(501))
        let draw = batch.draw()
        var expected = batch.tiles
        expected[6] = 501
        #expect(draw.tiles == expected)
        #expect(draw.winningIndex == 6)
    }

    @Test func drawMatchesOriginalSpinsAndSum() throws {
        let spins = [[1, 2, 1], [10, 90], [4], [200, 300, 400, 500]]
        let batch = try #require(PaySpinBatch(spins: spins))
        let draw = batch.draw()
        #expect(draw.awards.count == spins.count)
        #expect(zip(spins, draw.awards).allSatisfy { $0.contains($1) })
        #expect(draw.tiles[draw.winningIndex] == draw.awards.reduce(0, +))
    }

    @Test func constantRangeAndLargestRepresentableTotal() throws {
        let batch = try #require(PaySpinBatch(spins: [[Int.max - 1], [1, 1], [0]]))
        #expect(batch.range == Int.max...Int.max)
        #expect(batch.tiles == Array(repeating: Int.max, count: 15))
        #expect(batch.draw().awards == [Int.max - 1, 1, 0])
    }

    @Test func rejectsInvalidInputsAndAnyPossibleOverflow() {
        #expect(PaySpinBatch(spins: []) == nil)
        #expect(PaySpinBatch(spins: [[1]]) == nil)
        #expect(PaySpinBatch(spins: [[1], []]) == nil)
        #expect(PaySpinBatch(spins: [[1], [2, -1]]) == nil)
        #expect(PaySpinBatch(spins: [[0, Int.max], [1]], winningIndices: [0, 0]) == nil)
        #expect(PaySpinBatch(spins: [[1], [2]], winningIndices: [0]) == nil)
        #expect(PaySpinBatch(spins: [[1], [2]], winningIndices: [-1, 0]) == nil)
        #expect(PaySpinBatch(spins: [[1], [2]], winningIndices: [0, 1]) == nil)
    }

    @Test func payExampleRevealsOneTotalAndReturnsToReady() throws {
        let batch = try #require(PaySpinBatch(spins: PayExample.spins, winningIndices: PayExample.winners))
        #expect(batch.count == 7)
        #expect(batch.range == 75...7_500)

        let model = SpinAndWinModel()
        model.start(batch: batch, at: 0, reduceMotion: false)
        let spin = try #require(model.spin)
        #expect(spin.awards == [50, 500, 100, 250, 375, 1_000, 2_000])
        #expect(model.combinedTiles?[spin.winningIndex] == 4_275)
        _ = model.advance(at: spin.landsAt - 0.1)
        #expect(model.phase == .spinning)
        #expect(model.result == nil)

        #expect(model.advance(at: spin.landsAt) == Double(spin.winningIndex))
        #expect(model.phase == .revealing)
        #expect(model.result == 4_275)
        _ = model.advance(at: spin.landsAt + 1.2)
        #expect(model.phase == .counting)
        #expect(spin.countProgress(afterLanding: 2) == 0)
        #expect(spin.countedPoints(total: 4_275, progress: 0.5) == 775)
        _ = model.advance(at: spin.landsAt + 4.2)
        #expect(model.phase == .celebrating)
        #expect(spin.countProgress(afterLanding: 4.2) == 1)
        #expect(model.result == 4_275)
        _ = model.advance(at: spin.landsAt + 6.6)
        #expect(model.phase == .closing)
        _ = model.advance(at: spin.landsAt + 7.6)
        #expect(model.phase == .ready)
        #expect(model.combinedTiles == nil)
        #expect(model.spin == nil)
        #expect(model.result == nil)
    }

    @Test func counterAddsEveryAwardIncludingRepeats() throws {
        let batch = try #require(PaySpinBatch(spins: [[5, 5], [5], [5], [15]]))
        let model = SpinAndWinModel()
        model.start(batch: batch, at: 0, reduceMotion: false)
        let spin = try #require(model.spin)
        _ = model.advance(at: spin.landsAt)
        let total = try #require(model.result)
        #expect(total == 30)
        let subtotals = (0...4).map { spin.countedPoints(total: total, progress: Double($0) / 4) }
        #expect(subtotals == [0, 5, 10, 15, 30])
    }

    @Test(arguments: [0.0, 2.5])
    func skipPreservesDrawAndAllowsReplay(after delay: Double) throws {
        let first = try #require(PaySpinBatch(spins: [[10, 50], [20, 70]], winningIndices: [1, 0]))
        let next = try #require(PaySpinBatch(spins: [[2], [3]]))
        let model = SpinAndWinModel()
        model.start(batch: first, at: 10, reduceMotion: false)
        let original = try #require(model.spin)
        let skipTime = 10 + delay
        _ = model.advance(at: skipTime)
        model.start(batch: next, at: skipTime, reduceMotion: false)
        model.skip(at: skipTime)
        model.skip(at: skipTime + 0.1)
        #expect(model.spin?.landsAt == skipTime)
        #expect(model.advance(at: skipTime + 0.1) == Double(original.winningIndex))
        #expect(model.spin?.awards == [50, 20])
        #expect(model.result == 70)
        #expect(model.phase == .revealing)

        _ = model.advance(at: skipTime + 4.2)
        #expect(model.phase == .celebrating)
        _ = model.advance(at: skipTime + original.resetAfter + 0.1)
        model.start(batch: next, at: 30, reduceMotion: false)
        let replay = try #require(model.spin)
        #expect(model.result == nil)
        #expect(replay.awards == [2, 3])
        _ = model.advance(at: replay.landsAt)
        #expect(model.result == 5)
    }

    @Test func reducedMotionShowsFullCombinedAwardWithoutCounting() throws {
        let batch = try #require(PaySpinBatch(spins: [[12], [8]]))
        let model = SpinAndWinModel()
        model.start(batch: batch, at: 1, reduceMotion: true)
        let spin = try #require(model.spin)
        #expect(spin.landsAt == 1)
        #expect(model.advance(at: 1) == Double(spin.winningIndex))
        #expect(model.result == 20)
        #expect(model.phase == .revealing)
        _ = model.advance(at: 1.01)
        #expect(model.phase == .celebrating)
        #expect(spin.countProgress(afterLanding: 0) == 1)
        #expect(model.tick == 0)
        _ = model.advance(at: 5)
        #expect(model.phase == .ready)
    }
}
