import ChronoArchiveExtension
import SwiftUI
import UIKit
import WidgetKit

/// Entry point of the widget extension. Registers every animated test widget and installs
/// the provider that compiles each kind for the requesting host.
@main
struct TestDriveWidgetBundle: WidgetBundle {

    // MARK: - Initializer

    init() {
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        ChronoArchiveExtensionRuntime.installRawArchiveProvider { context in
            guard let widget = TestWidget(kind: context.widgetKind) else { return nil }
            let request = ChronoArchiveCompiler.CompileRequest.matching(
                template: context.template, isPlaceholder: context.isPlaceholder
            )
            return try widget.compile(
                request: request, animate: !context.isPreview && !reduceMotion
            ).data
        }
    }

    // MARK: - Body

    var body: some Widget {
        AquariumWidget()
        HalloweenMoonWidget()
        FlockWidget()
        CityFireworksWidget()
        HourglassWidget()
        SnowyCabinWidget()
        JapaneseGardenWidget()
        FireplaceWidget()
        LivingWeatherWidget()
        LavaLampWidget()
        SplitFlapWidget()
        MetalSplitFlapWidget()
        OrbitWidget()
        PulseWidget()
        LiquidWidget()
        GlassWidget()
        GreenDigitsWidget()
        ApertureWidget()
        TickingDialWidget()
    }
}
