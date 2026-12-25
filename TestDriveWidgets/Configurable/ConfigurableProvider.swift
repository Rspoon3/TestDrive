import AppIntents
import WidgetKit

/// Turns the person's choice into a one-entry timeline for the shell widget.
///
/// The entry only records *which* widget was chosen. The archive hook compiles the real animated content afterwards.
struct ConfigurableProvider: AppIntentTimelineProvider {

    func placeholder(in context: Context) -> ConfigurableEntry {
        ConfigurableEntry(date: .now, widget: .featured)
    }

    func snapshot(for configuration: ChooseWidgetIntent, in context: Context) async -> ConfigurableEntry {
        entry(for: configuration)
    }

    func timeline(for configuration: ChooseWidgetIntent, in context: Context) async -> Timeline<ConfigurableEntry> {
        let entry = entry(for: configuration)
        // Ask for a fresh timeline when the chosen widget's archive runs out. Countdowns need this most.
        let next = entry.date.addingTimeInterval(max(60, entry.widget.reloadInterval))
        return Timeline(entries: [entry], policy: .after(next))
    }

    // MARK: - Private Helpers

    private func entry(for configuration: ChooseWidgetIntent) -> ConfigurableEntry {
        ConfigurableEntry(date: .now, widget: configuration.choice?.widget ?? .featured)
    }
}
