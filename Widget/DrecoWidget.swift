import AppIntents
import SwiftUI
import WidgetKit

struct DrecoConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Dreco’yu düzenle"

    @Parameter(title: "İçerik", default: .clock)
    var style: DrecoStyle

    @Parameter(title: "Tema", default: .night)
    var theme: DrecoTheme
}

struct DrecoEntry: TimelineEntry {
    let date: Date
    let configuration: DrecoConfiguration
}

struct DrecoProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> DrecoEntry {
        DrecoEntry(date: .now, configuration: DrecoConfiguration())
    }

    func snapshot(for configuration: DrecoConfiguration, in context: Context) async -> DrecoEntry {
        DrecoEntry(date: .now, configuration: configuration)
    }

    func timeline(for configuration: DrecoConfiguration, in context: Context) async -> Timeline<DrecoEntry> {
        let now = Date.now
        let calendar = Calendar.current
        let component: Calendar.Component = configuration.style == .clock ? .minute : .day
        let intervalStart = calendar.dateInterval(of: component, for: now)?.start ?? now
        let count = component == .minute ? 360 : 7
        let future = (1...count).compactMap { offset in
            calendar.date(byAdding: component, value: offset, to: intervalStart)
        }
        let entries = ([now] + future).map { DrecoEntry(date: $0, configuration: configuration) }
        return Timeline(entries: entries, policy: .atEnd)
    }
}

@main
struct DrecoWidgetBundle: WidgetBundle {
    var body: some Widget {
        DrecoPhotoWidget()
        DrecoWidget()
    }
}

struct DrecoWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Dreco", intent: DrecoConfiguration.self, provider: DrecoProvider()) { entry in
            DrecoFace(date: entry.date, style: entry.configuration.style, theme: entry.configuration.theme)
                .containerBackground(entry.configuration.theme.background, for: .widget)
        }
        .configurationDisplayName("Dreco")
        .description("Saat veya takvim için bir tema seç.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
