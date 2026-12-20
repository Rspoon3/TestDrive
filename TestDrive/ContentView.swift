import SwiftUI

/// Close the wheel to switch between the Pay demo and the original single spin.
struct ContentView: View {
    @State private var points = [45, 5_000, 15, 55, 40, 20, 40, 30, 5, 1_000, 25, 10, 35, 5, 25]
    @State private var winner: Int?
    @State private var paySpins = PayExample.spins
    @State private var payWinners: [Int]? = PayExample.winners
    @State private var isCombined = true
    @State private var result: Int?
    @State private var showingWheel = true

    var body: some View {
        if !showingWheel {
            PrizeSetup(points: points, winner: winner, paySpins: paySpins, payWinners: payWinners,
                       isCombined: isCombined, lastResult: result, play: openWheel)
        } else if isCombined {
            SpinAndWinView(paySpins: paySpins, winningIndices: payWinners, onClose: close) { result = $0 }
        } else {
            SpinAndWinView(points: points, winningIndex: winner, onClose: close) { result = $0 }
        }
    }

    private func close() {
        showingWheel = false
    }

    private func openWheel(_ spins: [[Int]], _ winners: [Int]?) {
        guard let first = spins.first else { return }
        isCombined = spins.count > 1
        if isCombined {
            paySpins = spins
            payWinners = winners
        } else {
            points = first
            winner = winners?.first
        }
        showingWheel = true
    }
}

#Preview {
    ContentView()
}
