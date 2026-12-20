import SwiftUI

/// Plays a reusable vertical prize reel. Entries are ordered top to bottom from
/// the initial center tile. Omit winningIndex for a uniform draw over the entries.
struct SpinAndWinView: View {
    let points: [Int]
    var winningIndex: Int? = nil
    var onClose: (() -> Void)? = nil
    var onWin: (Int) -> Void = { _ in }

    var body: some View {
        if points.isEmpty || winningIndex.map({ !points.indices.contains($0) }) == true {
            ContentUnavailableView("Check the prize list", systemImage: "exclamationmark.triangle",
                                   description: Text("Provide at least one prize and a valid winning tile."))
        } else {
            SpinStage(points: points, winningIndex: winningIndex, onClose: onClose, onWin: onWin)
                .id(points)
                .preferredColorScheme(.dark)
        }
    }
}

#Preview("Custom prizes") {
    SpinAndWinView(points: [25, 5_000, 25, 75, 300], winningIndex: 1)
}
