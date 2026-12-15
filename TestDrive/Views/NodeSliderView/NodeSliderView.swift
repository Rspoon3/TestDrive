//
//  NodeSliderView.swift
//  TestDrive
//

import SwiftUI

/// A demo of the linear node slider: timed fill buttons and a slider to set the fill by hand.
struct NodeSliderView: View {
    @State private var viewModel = NodeSliderViewModel()

    // MARK: - Body

    var body: some View {
        @Bindable var viewModel = viewModel

        NavigationStack {
            VStack(spacing: 32) {
                Picker("Method", selection: $viewModel.method) {
                    ForEach(NodeSliderAnimationMethod.allCases) { method in
                        Text(method.title).tag(method)
                    }
                }
                .pickerStyle(.segmented)

                Track
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Fill")
                    .accessibilityValue(viewModel.percentText)

                NodeSliderPercentText(progress: viewModel.progress)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Animate fill")
                        .font(.headline)

                    HStack(spacing: 12) {
                        ForEach(viewModel.durations, id: \.self) { duration in
                            Button(viewModel.title(for: duration)) {
                                viewModel.animateFill(over: duration)
                            }
                            .buttonStyle(.borderedProminent)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Drag to fill")
                        .font(.headline)

                    Slider(value: $viewModel.progress, in: 0...1) { isEditing in
                        if isEditing {
                            viewModel.beginScrubbing()
                        }
                    }
                    .disabled(viewModel.isSwiftUIAnimationRunning)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
            .frame(maxHeight: .infinity, alignment: .top)
            .navigationTitle("Node Slider")
        }
    }

    // MARK: - Private Views

    /// The track for the selected animation method.
    @ViewBuilder
    private var Track: some View {
        switch viewModel.method {
        case .frameLoop:
            NodeSliderTrack(progress: viewModel.progress)
        case .mask:
            NodeSliderMaskTrack(progress: viewModel.progress)
        case .shape:
            NodeSliderShapeTrack(progress: viewModel.progress)
        }
    }
}

#Preview {
    NodeSliderView()
}
