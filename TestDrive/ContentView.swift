//
//  ContentView.swift
//  TestDrive
//
//  Created by Ricky Witherspoon on 10/26/25.
//

import SFSymbols
import SwiftUI

struct ContentView: View {
    // MARK: - Body

    var body: some View {
        TabView {
            Tab {
                ConfettiTabView()
            } label: {
                Label("Confetti", symbol: .sparkles)
            }

            Tab {
                SwiftUIConfettiTabView()
            } label: {
                Label("SwiftUI", symbol: .sparkle)
            }

            Tab {
                MetalConfettiTabView()
            } label: {
                Label("Metal", symbol: .star)
            }
        }
    }
}

#Preview {
    ContentView()
}
