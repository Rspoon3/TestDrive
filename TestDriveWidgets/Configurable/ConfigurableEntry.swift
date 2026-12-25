import WidgetKit

/// The single timeline entry the configurable widget's shell renders: which widget to show.
struct ConfigurableEntry: TimelineEntry {
    let date: Date

    /// The widget the archive hook should compile for this entry.
    let widget: TestWidget
}
