/// A single reel showing possible totals for several independent Pay spins.
struct PaySpinBatch: Hashable {
    let count: Int
    let range: ClosedRange<Int>
    let tiles: [Int]

    private let spins: [[Int]]
    private let winningIndices: [Int]?

    init?(spins: [[Int]], winningIndices: [Int]? = nil) {
        guard spins.count >= 2 else { return nil }
        if let winningIndices {
            guard winningIndices.count == spins.count,
                  zip(spins, winningIndices).allSatisfy({ $0.indices.contains($1) }) else { return nil }
        }

        // Combine matching ranks to cover both extremes, then stagger the same
        // samples to include mixed outcomes without enumerating every combination.
        var aligned = Array(repeating: 0, count: 15)
        var staggered = aligned
        for (index, spin) in spins.enumerated() {
            let values = Set(spin).sorted()
            guard let low = values.first, let high = values.last,
                  low >= 0, high <= Int.max - aligned[14] else { return nil }

            for rank in aligned.indices {
                let value = values[(rank * (values.count - 1) + 7) / 14]
                aligned[rank] += value
                staggered[(rank + index * 7) % 15] += value
            }
        }

        self.spins = spins
        self.winningIndices = winningIndices
        count = spins.count
        range = aligned[0]...aligned[14]

        let totals = Set(aligned + staggered).sorted()
        // The reel wraps at row zero. Show the minimum two rows above it
        // and reserve the gold tile immediately below it for the maximum.
        let ranks = [6, 14, 3, 11, 5, 13, 7, 1, 9, 4, 12, 2, 8, 0, 10]
        tiles = ranks.map { totals[($0 * (totals.count - 1) + 7) / 14] }
    }

    func draw() -> (awards: [Int], tiles: [Int], winningIndex: Int) {
        // Draw from the original lists so repeated entries keep their weight.
        let awards = spins.enumerated().map { index, spin in
            spin[winningIndices?[index] ?? Int.random(in: spin.indices)]
        }
        let total = awards.reduce(0, +)
        if total == range.upperBound { return (awards, tiles, 1) }
        if let index = tiles.firstIndex(of: total) { return (awards, tiles, index) }

        // Replace an offscreen middle prize without changing the starting view.
        var reel = tiles
        reel[6] = total
        return (awards, reel, 6)
    }
}
