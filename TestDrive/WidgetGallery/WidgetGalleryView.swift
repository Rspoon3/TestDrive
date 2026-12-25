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
                        Text("Previews animate here. Add the real widgets from the Home Screen widget picker (search \"TestDrive\").")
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
            }
            .onOpenURL { url in
                viewModel.handle(url: url)
            }
        }
    }

    // MARK: - Private Views

    private func WidgetCard(_ widget: TestWidget) -> some View {
        let isHighlighted = viewModel.highlightedWidget == widget

        return VStack(alignment: .leading, spacing: 12) {
            ChronoPreviewView(
                document: viewModel.document(for: widget),
                family: viewModel.family,
                colorSchemeOverride: .dark
            )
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
