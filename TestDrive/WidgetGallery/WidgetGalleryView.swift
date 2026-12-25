import ChronoArchiveKit
import SwiftUI

/// Lists every animated test widget with a live in-app preview and its compile status.
struct WidgetGalleryView: View {
    @State private var viewModel: WidgetGalleryViewModel

    // MARK: - Initializer

    /// Creates the gallery.
    /// - Parameter viewModel: The view model to use. Defaults to a new one.
    init(viewModel: WidgetGalleryViewModel = WidgetGalleryViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 20) {
                        Text("Previews animate here. To put one on your Home Screen, add the Animated Widget from the widget picker (search \"TestDrive\"), then touch and hold it, tap Edit Widget, and choose which one to show.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        ForEach(viewModel.widgets) { widget in
                            WidgetCard(widget)
                                .id(widget)
                        }
                    }
                    .padding(16)
                }
                .onChange(of: viewModel.highlightedWidget) { _, widget in
                    if let widget {
                        withAnimation { proxy.scrollTo(widget, anchor: .center) }
                    }
                }
            }
            .navigationTitle("Animated Widgets")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Picker("Size", selection: $viewModel.family) {
                        Text("Small").tag(ChronoWidgetFamily.systemSmall)
                        Text("Medium").tag(ChronoWidgetFamily.systemMedium)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 160)
                }
                // The segmented control draws its own glass. Without this, the toolbar adds a second capsule behind it.
                .sharedBackgroundVisibility(.hidden)
            }
            .onOpenURL { url in
                viewModel.handle(url: url)
            }
            .task {
                await viewModel.compileReports()
            }
        }
    }

    // MARK: - Private Views

    /// The real countdown widgets tick through archive animations, but the in-app preview renderer animates against
    /// an absolute clock, so it rebuilds a single entry every second instead. Other widgets animate on their own,
    /// so their document is reused.
    @ViewBuilder
    private func Preview(_ widget: TestWidget) -> some View {
        switch widget.renderer {
        case .fireworks:
            let size = viewModel.family.defaultPointSize
            CityFireworksView()
                .aspectRatio(size.width / size.height, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 22))
        case .scene(let scene):
            let size = viewModel.family.defaultPointSize
            AmbientScenePreview(scene: scene, size: size)
                .aspectRatio(size.width / size.height, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 22))
                .accessibilityLabel(widget.summary)
        case .splitFlap(let metal):
            SplitFlapPreview(family: viewModel.family, metal: metal)
        case .document(let make) where widget.isCountdown:
            CountdownPreview(family: viewModel.family) { now in
                make(widget.deepLink, now, 1)
            }
        case .document(let make):
            ChronoPreviewView(
                document: viewModel.document(for: widget) ?? make(widget.deepLink, .now, 1),
                family: viewModel.family,
                colorSchemeOverride: .dark
            )
        }
    }

    private func WidgetCard(_ widget: TestWidget) -> some View {
        let isHighlighted = viewModel.highlightedWidget == widget

        return VStack(alignment: .leading, spacing: 12) {
            Preview(widget)
                .frame(maxWidth: viewModel.family == .systemSmall ? 158 : 338)
                .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 4) {
                Text(widget.displayName)
                    .font(.headline)
                Text(widget.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(widget.effects.joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.tint)
                Text(viewModel.archiveSummary(for: widget))
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(.tint, lineWidth: isHighlighted ? 3 : 0)
        }
        .animation(.default, value: isHighlighted)
    }
}

#Preview {
    WidgetGalleryView()
}
