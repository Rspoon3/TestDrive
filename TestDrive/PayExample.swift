/// Seven independent games with different prize tables. The preset lands on 4,275.
enum PayExample {
    static let spins = [
        [5, 10, 25, 50, 100, 500],
        [10, 20, 50, 250, 500, 1_000],
        [5, 20, 50, 100, 500],
        [10, 25, 50, 250, 500, 1_000],
        [15, 30, 100, 375, 750],
        [5, 20, 100, 500, 1_000, 1_250],
        [25, 50, 100, 500, 2_000, 2_500],
    ]
    static let winners = [3, 4, 3, 3, 3, 4, 4]
}
