//
//  EndoscopeCameraView.swift
//  TestDrive
//

import SFSymbols
import SwiftUI

/// Live preview for the USB-C "supercamera" endoscope.
struct EndoscopeCameraView: View {
    @State private var viewModel = EndoscopeCameraViewModel()
    @State private var previewSize = CGSize(width: 1, height: 1)
    @State private var pinchStartScale: Double?
    @State private var lastDragTranslation = CGSize.zero
    @AppStorage("endoscope.appearance") private var appearance = Appearance.system
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme

    /// The light or dark choice made with the toolbar button.
    private enum Appearance: String {
        case system, light, dark

        var colorScheme: ColorScheme? {
            switch self {
            case .system: nil
            case .light: .light
            case .dark: .dark
            }
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                if proxy.size.width > proxy.size.height {
                    // Landscape: the preview fills the height and the controls scroll beside it.
                    HStack(alignment: .top, spacing: 16) {
                        PreviewArea()
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                        ScrollView {
                            ControlsSection()
                        }
                        .frame(maxWidth: 360)
                    }
                    .padding()
                } else {
                    // Portrait: stack everything in a single scrolling column.
                    ScrollView {
                        VStack(spacing: 16) {
                            PreviewArea()
                            ControlsSection()
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Endoscope")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    ImageToolButtons()
                }
            }
        }
        .preferredColorScheme(appearance.colorScheme)
        .onAppear {
            viewModel.start()
        }
        .onDisappear {
            viewModel.stop()
        }
        .onChange(of: scenePhase) { _, newPhase in
            // Release the camera while backgrounded so it doesn't keep streaming.
            if newPhase == .active {
                viewModel.start()
            } else if newPhase == .background {
                viewModel.stop()
            }
        }
    }

    // MARK: - Private Views

    private func PreviewArea() -> some View {
        ZStack {
            Color.black

            if let image = viewModel.displayImage {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                Image(symbol: .camera)
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
            }
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 12))
        .overlay {
            // Keeps the black preview visible against a dark background.
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(.quaternary)
        }
        .onGeometryChange(for: CGSize.self, of: \.size) { previewSize = $0 }
        .gesture(pinchGesture)
        // Only claim drags while zoomed in, so an unzoomed preview never blocks scrolling.
        .simultaneousGesture(panGesture, isEnabled: viewModel.zoom.isZoomed)
        .onTapGesture(count: 2) {
            withAnimation { viewModel.resetZoom() }
        }
        .overlay(alignment: .topLeading) {
            if viewModel.isRecording {
                RecordingBadge()
            }
        }
        .overlay(alignment: .topTrailing) {
            if viewModel.status == .streaming {
                Text("\(viewModel.framesPerSecond) fps")
                    .font(.caption.monospacedDigit())
                    .padding(6)
                    .background(.ultraThinMaterial, in: .capsule)
                    .padding(8)
            }
        }
    }

    private func RecordingBadge() -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(.red)
                .frame(width: 10, height: 10)

            Text(viewModel.recordingDuration, format: .time(pattern: .minuteSecond))
                .font(.caption.monospacedDigit())
        }
        .padding(6)
        .background(.ultraThinMaterial, in: .capsule)
        .padding(8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Recording")
    }

    /// Rotate, flip, black and white, and light or dark.
    private func ImageToolButtons() -> some View {
        Group {
            Button {
                withAnimation { viewModel.rotate() }
            } label: {
                Label("Rotate", symbol: .rotateRight)
            }

            Button {
                viewModel.mirror()
            } label: {
                Label("Flip", symbol: .arrowTriangleheadLeftAndRightRighttriangleLeftRighttriangleRight)
            }
            .symbolVariant(viewModel.orientation.isMirrored ? .fill : .none)

            Button {
                viewModel.toggleGrayscale()
            } label: {
                Label(
                    "Black and White",
                    symbol: viewModel.isGrayscale ? .circleLefthalfFilled : .circleLefthalfStripedHorizontal
                )
            }
            .accessibilityValue(viewModel.isGrayscale ? "On" : "Off")

            Button {
                appearance = isDark ? .light : .dark
            } label: {
                Label(isDark ? "Light Mode" : "Dark Mode", symbol: isDark ? .sunMaxFill : .moonFill)
            }
        }
        .labelStyle(.iconOnly)
    }

    /// Everything below the preview: zoom, shutter, status and diagnostics.
    private func ControlsSection() -> some View {
        VStack(spacing: 16) {
            ZoomSection()
            CaptureSection()
            StatusSection()
            DiagnosticsSection()
        }
    }

    private func ZoomSection() -> some View {
        HStack(spacing: 12) {
            Button {
                viewModel.zoomOut()
            } label: {
                Image(symbol: .minusMagnifyingglass)
            }
            .disabled(viewModel.zoom.scale <= EndoscopeZoom.scaleRange.lowerBound)

            Slider(value: zoomBinding, in: EndoscopeZoom.scaleRange)

            Button {
                viewModel.zoomIn()
            } label: {
                Image(symbol: .plusMagnifyingglass)
            }
            .disabled(viewModel.zoom.scale >= EndoscopeZoom.scaleRange.upperBound)

            Button {
                withAnimation { viewModel.resetZoom() }
            } label: {
                Text("\(viewModel.zoom.scale, format: .number.precision(.fractionLength(1)))×")
                    .monospacedDigit()
            }
            .buttonStyle(.bordered)
            .disabled(!viewModel.zoom.isZoomed)
        }
        .buttonStyle(.borderless)
        .accessibilityElement(children: .contain)
    }

    private func CaptureSection() -> some View {
        VStack(spacing: 12) {
            Picker("Mode", selection: $viewModel.captureMode) {
                Text("Photo").tag(EndoscopeCameraViewModel.CaptureMode.photo)
                Text("Video").tag(EndoscopeCameraViewModel.CaptureMode.video)
            }
            .pickerStyle(.segmented)
            .disabled(viewModel.isRecording)

            HStack {
                LastCaptureThumbnail()
                    .frame(maxWidth: .infinity, alignment: .leading)

                ShutterButton()

                // Balances the thumbnail so the shutter stays centered.
                Color.clear
                    .frame(width: 56, height: 56)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }

            if let notice = viewModel.notice {
                Label(notice.text, symbol: notice.isError ? .exclamationmarkTriangle : .checkmarkCircle)
                    .font(.footnote)
                    .foregroundStyle(notice.isError ? .red : .secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .transition(.opacity)
            }
        }
        .animation(.default, value: viewModel.notice)
    }

    private func LastCaptureThumbnail() -> some View {
        Group {
            if let lastCapture = viewModel.lastCapture {
                Image(uiImage: lastCapture)
                    .resizable()
                    .scaledToFill()
            } else {
                Color.secondary.opacity(0.2)
                    .overlay {
                        Image(symbol: .photo)
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .frame(width: 56, height: 56)
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityLabel("Last capture")
    }

    private func ShutterButton() -> some View {
        Button {
            viewModel.shutterTapped()
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(.primary, lineWidth: 4)

                switch viewModel.captureMode {
                case .photo:
                    Circle()
                        .fill(.primary)
                        .padding(8)
                case .video:
                    RoundedRectangle(cornerRadius: viewModel.isRecording ? 8 : 30)
                        .fill(.red)
                        .padding(viewModel.isRecording ? 20 : 8)
                }
            }
            .frame(width: 72, height: 72)
            .animation(.snappy, value: viewModel.isRecording)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.displayImage == nil)
        .accessibilityLabel(shutterLabel)
    }

    private func StatusSection() -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(statusTitle, symbol: statusSymbol)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let detail = statusDetail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let hint = viewModel.searchHint {
                Text(hint)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if case .failed = viewModel.status {
                Button("Try Again") {
                    viewModel.start()
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func DiagnosticsSection() -> some View {
        DisclosureGroup("Diagnostics") {
            VStack(alignment: .leading, spacing: 6) {
                if let summary = viewModel.deviceSummary {
                    Text(summary)
                }

                if viewModel.accessorySummaries.isEmpty {
                    Text("No USB cameras reported by iOS.")
                } else {
                    ForEach(viewModel.accessorySummaries, id: \.self) { summary in
                        Text(summary)
                    }
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
        }
    }

    // MARK: - Private Helpers

    private var zoomBinding: Binding<Double> {
        Binding(
            get: { viewModel.zoom.scale },
            set: { viewModel.setZoomScale($0) }
        )
    }

    /// Whether the app is currently showing dark colors, whether chosen here or by the system.
    private var isDark: Bool {
        (appearance.colorScheme ?? colorScheme) == .dark
    }

    /// The preview's shape follows the picture, which turns portrait after a quarter turn.
    private var aspectRatio: Double {
        if let image = viewModel.displayImage {
            Double(image.width) / Double(image.height)
        } else {
            4 / 3
        }
    }

    private var shutterLabel: String {
        switch viewModel.captureMode {
        case .photo: "Take Photo"
        case .video: viewModel.isRecording ? "Stop Recording" : "Start Recording"
        }
    }

    /// Pinch to change magnification relative to where the pinch began.
    private var pinchGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                let start = pinchStartScale ?? viewModel.zoom.scale
                pinchStartScale = start
                viewModel.setZoomScale(start * value.magnification)
            }
            .onEnded { _ in
                pinchStartScale = nil
            }
    }

    /// Drag to move around while zoomed. Dragging right reveals content on the left, like a map.
    private var panGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard viewModel.zoom.isZoomed else { return }
                let delta = CGSize(
                    width: value.translation.width - lastDragTranslation.width,
                    height: value.translation.height - lastDragTranslation.height
                )
                lastDragTranslation = value.translation

                // Convert points on screen into a fraction of the visible region.
                viewModel.panZoom(
                    dx: -delta.width / previewSize.width,
                    dy: -delta.height / previewSize.height
                )
            }
            .onEnded { _ in
                lastDragTranslation = .zero
            }
    }

    private var statusTitle: String {
        switch viewModel.status {
        case .searching: "Waiting for camera"
        case .connecting: "Connecting…"
        case .streaming: "Streaming"
        case .failed: "Connection failed"
        }
    }

    private var statusDetail: String? {
        switch viewModel.status {
        case .searching: "Plug the endoscope into the USB-C port."
        case .connecting(let name): name
        case .streaming: nil
        case .failed(let message): message
        }
    }

    private var statusSymbol: SFSymbol {
        switch viewModel.status {
        case .searching: .cableConnector
        case .connecting: .arrowTrianglehead2ClockwiseRotate90
        case .streaming: .checkmarkCircle
        case .failed: .exclamationmarkTriangle
        }
    }
}

#Preview {
    EndoscopeCameraView()
}
