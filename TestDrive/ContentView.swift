import SwiftUI

/// The demo opens on the wheel. Close it to try a different set of prizes.
struct ContentView: View {
    @State private var points = [45, 5_000, 15, 55, 40, 20, 40, 30, 5, 1_000, 25, 10, 35, 5, 25]
    @State private var winner: Int?
    @State private var result: Int?
    @State private var showingWheel = true

    var body: some View {
        if showingWheel {
            SpinAndWinView(points: points, winningIndex: winner, onClose: { showingWheel = false }) {
                result = $0
            }
        } else {
            PrizeSetup(points: points, winner: winner, lastResult: result) { values, index in
                points = values
                winner = index
                showingWheel = true
            }
        }
    }
}

#Preview {
    ContentView()
}
