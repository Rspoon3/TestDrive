import SwiftUI

struct GuidePicker: View {
    @Binding var guide: MapGuide

    var body: some View {
        ViewThatFits(in: .horizontal) {
            options(showNames: true)
            options(showNames: false)
        }
        .padding(3)
        .background(.black.opacity(0.21), in: .capsule)
        .sensoryFeedback(.selection, trigger: guide)
    }

    private func options(showNames: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(MapGuide.allCases, id: \.self) { option in
                let selected = guide == option
                Button {
                    guide = option
                } label: {
                    HStack(spacing: 5) {
                        Image(option.character)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 23, height: 25)
                        if showNames {
                            Text(option.rawValue)
                                .font(.subheadline.bold())
                        }
                    }
                    .padding(.horizontal, 11)
                    .frame(height: 38)
                    .foregroundStyle(selected ? guide.background : .white)
                    .background(.white.opacity(selected ? 1 : 0), in: .capsule)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.rawValue)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier("guide-\(option.rawValue.lowercased())")
            }
        }
        .fixedSize()
        .padding(.vertical, -3)
    }
}
