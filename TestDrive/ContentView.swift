//
//  ContentView.swift
//  TestDrive
//
//  Created by Ricky Witherspoon on 10/26/25.
//

import SwiftUI

struct ContentView: View {
    @State private var guide = MapGuide.yumi
    @State private var progress = MapProgress(level: 2, stage: 2)

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("My journey")
                    .font(.title.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 6)
                GuidePicker(guide: $guide)
            }

            CampusMap(guide: guide, progress: $progress)

            ProgressControls(guide: guide, progress: $progress)
                .padding(.horizontal, 4)
        }
        .fontDesign(.rounded)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .foregroundStyle(.white)
        .frame(maxWidth: 540)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(guide.background)
    }
}

#Preview {
    ContentView()
}

#Preview("Full map", traits: .fixedLayout(width: 1388, height: 710)) {
    HStack(spacing: 0) {
        ForEach([2, 5, 8, 11], id: \.self) { level in
            CampusMap(guide: .yumi, progress: .constant(MapProgress(level: level, stage: 3)))
        }
    }
    .fontDesign(.rounded)
}

#Preview("Compact", traits: .fixedLayout(width: 320, height: 590)) {
    ContentView()
        .environment(\.dynamicTypeSize, .accessibility2)
}
