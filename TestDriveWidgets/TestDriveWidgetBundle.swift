import ChronoArchiveExtension
import OSLog
import SwiftUI
import UIKit
import WidgetKit

/// Entry point of the widget extension. Registers the one configurable widget and installs the provider that
/// compiles whichever animated widget it was set to show.
@main
struct TestDriveWidgetBundle: WidgetBundle {

    // MARK: - Initializer

    init() {
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        let logger = Logger(subsystem: "com.rspoon3.TestDrive.Widgets", category: "Archive")
        let installed = ChronoArchiveExtensionRuntime.installRawArchiveProvider { context in
            // The shell widget put its chosen widget's link in the template. If it can't be read, show the featured
            // widget rather than leaving the shell blank.
            let selection = TestWidget(templateArchive: context.templateArchiveData)
            let widget = selection ?? .featured
            let request = ChronoArchiveCompiler.CompileRequest.matching(
                template: context.template, isPlaceholder: context.isPlaceholder
            )
            let animate = !context.isPreview && !context.isPlaceholder && !reduceMotion
            logger.info("Requested \(widget.rawValue, privacy: .public) fallback=\(selection == nil) family=\(context.family.rawValue) animated=\(animate)")
            do {
                let data = try widget.compile(request: request, animate: animate).data
                logger.info("Compiled \(widget.rawValue, privacy: .public) archive bytes=\(data.count)")
                return data
            } catch {
                logger.error("Archive failed for \(widget.rawValue, privacy: .public): \(error.localizedDescription, privacy: .public)")
                throw error
            }
        }
        if !installed { logger.error("Widget archive provider failed to install") }
    }

    // MARK: - Body

    var body: some Widget {
        ConfigurableWidget()
    }
}
