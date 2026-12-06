import AppIntents
import SwiftUI
import WidgetKit

struct SavedPhoto: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Fotoğraf tasarımı"
    static let defaultQuery = SavedPhotoQuery()

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct SavedPhotoQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [SavedPhoto] {
        identifiers.compactMap { id in
            PhotoLibrary.shared?.read(id).map { SavedPhoto(id: $0.id, name: $0.name) }
        }
    }

    func suggestedEntities() async throws -> [SavedPhoto] {
        (try? PhotoLibrary.shared?.list())?.map { SavedPhoto(id: $0.id, name: $0.name) } ?? []
    }

    func defaultResult() async -> SavedPhoto? {
        try? await suggestedEntities().first
    }
}

struct PhotoConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Fotoğraf seç"
    static let description = IntentDescription("Dreco’da kaydettiğin bir tasarımı göster.")

    @Parameter(title: "Tasarım")
    var design: SavedPhoto?
}

struct PhotoEntry: TimelineEntry {
    let date: Date
    let design: PhotoDesign?
}

struct PhotoProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PhotoEntry {
        PhotoEntry(date: .now, design: nil)
    }

    func snapshot(for configuration: PhotoConfiguration, in context: Context) async -> PhotoEntry {
        entry(for: configuration)
    }

    func timeline(for configuration: PhotoConfiguration, in context: Context) async -> Timeline<PhotoEntry> {
        Timeline(entries: [entry(for: configuration)], policy: .after(.now.addingTimeInterval(3600)))
    }

    private func entry(for configuration: PhotoConfiguration) -> PhotoEntry {
        if let id = configuration.design?.id {
            return PhotoEntry(date: .now, design: PhotoLibrary.shared?.read(id))
        }
        return PhotoEntry(date: .now, design: (try? PhotoLibrary.shared?.list())?.first)
    }
}

struct DrecoPhotoWidget: Widget {
    static let kind = "DrecoPhoto"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: PhotoConfiguration.self, provider: PhotoProvider()) { entry in
            Group {
                if let design = entry.design {
                    PhotoFace(design)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "photo")
                            .font(.title2)
                        Text("Dreco’da fotoğraf ekle")
                            .font(.caption.weight(.medium))
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                }
            }
            .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Fotoğraf")
        .description("Kaydettiğin bir fotoğraf tasarımını Ana Ekrana ekle.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
