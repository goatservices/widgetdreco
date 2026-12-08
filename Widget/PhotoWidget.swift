import AppIntents
import SwiftUI
import WidgetKit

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
        if let id = configuration.design?.id, id != SavedPhoto.automatic.id {
            return PhotoEntry(date: .now, design: PhotoLibrary.shared?.read(id))
        }
        return PhotoEntry(date: .now, design: PhotoLibrary.shared?.latest())
    }
}

struct DrecoPhotoWidget: Widget {
    static let kind = "DrecoPhoto"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: PhotoConfiguration.self, provider: PhotoProvider()) { entry in
            Group {
                if let design = entry.design {
                    PhotoFace(design, isWidget: true)
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "photo")
                            .font(.title2)
                        Text("Dreco’da fotoğraf ekle")
                            .font(.caption.weight(.medium))
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .foregroundStyle(.white)
                }
            }
            .containerBackground(.black, for: .widget)
        }
        .configurationDisplayName("Fotoğraf")
        .description("Kaydettiğin bir fotoğraf tasarımını Ana Ekrana ekle.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
