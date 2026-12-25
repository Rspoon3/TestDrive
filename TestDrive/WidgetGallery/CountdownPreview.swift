import ChronoArchiveKit
import SwiftUI

/// An in-app preview of a countdown document that refreshes once a second.
///
/// `ChronoPreviewView` animates documents with an absolute clock, which would put a digit wheel at an arbitrary
/// slot. The wheels are built for the moment their entry starts, so this rebuilds the document each second and
/// draws it at the start of its timeline. The real widget animates continuously and needs no rebuild.
struct CountdownPreview: View {
    private let document: (_ now: Date) -> ChronoDocument
    private let family: ChronoWidgetFamily
    private let cornerRadius: CGFloat

    // MARK: - Initializer

    /// Creates the preview.
    /// - Parameters:
    ///   - family: The widget size to draw.
    ///   - cornerRadius: The corner radius of the clipped preview.
    ///   - document: Builds the document for a given moment.
    init(
        family: ChronoWidgetFamily,
        cornerRadius: CGFloat = 22,
        document: @escaping (_ now: Date) -> ChronoDocument
    ) {
        self.family = family
        self.cornerRadius = cornerRadius
        self.document = document
    }

    // MARK: - Body

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let size = family.defaultPointSize
            let rendered = ChronoVectorRenderer.renderCompositePreview(
                document: document(context.date),
                canvasSize: size,
                isDark: true,
                previewTime: 0
            )

            Group {
                if let image = rendered.image {
                    Image(decorative: image, scale: ChronoVectorRenderer.renderScale)
                        .resizable()
                        .interpolation(.high)
                } else {
                    Color.secondary.opacity(0.15)
                }
            }
            .aspectRatio(size.width / max(1, size.height), contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
            }
        }
    }
}
