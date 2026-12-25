import SwiftUI

struct CityFireworksPoster: View {
    var body: some View {
        Color.black.overlay {
            Image(CityFireworks.still)
                .resizable()
                .scaledToFill()
        }
        .clipped()
        .accessibilityLabel("Fireworks over a waterfront skyline")
    }
}
