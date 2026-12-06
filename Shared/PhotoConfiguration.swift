import AppIntents
import Foundation
import WidgetKit

struct SavedPhoto: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Fotoğraf tasarımı"
    static let defaultQuery = SavedPhotoQuery()
    static let automatic = SavedPhoto(id: UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0,
                                                       0, 0, 0, 0, 0, 0, 0, 0)),
                                      name: "Son kaydedilen")

    let id: UUID
    let name: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct SavedPhotoQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [SavedPhoto] {
        identifiers.compactMap { id in
            if id == SavedPhoto.automatic.id { return .automatic }
            return PhotoLibrary.shared?.read(id).map { SavedPhoto(id: $0.id, name: $0.name) }
        }
    }

    func suggestedEntities() async throws -> [SavedPhoto] {
        let designs = (try? PhotoLibrary.shared?.selections()) ?? []
        return [.automatic] + designs
    }

    func defaultResult() async -> SavedPhoto? {
        .automatic
    }
}

struct PhotoConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Fotoğraf seç"
    static let description = IntentDescription("Dreco’da kaydettiğin bir tasarımı göster.")

    @Parameter(title: "Tasarım")
    var design: SavedPhoto?
}
