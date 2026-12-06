import SwiftUI
import UIKit

struct PhotoDesign: Codable, Identifiable {
    var id = UUID()
    var title = ""
    var caption = ""
    var fill = true
    var shade = false
    var photo = Data()

    var name: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Fotoğraf" : title
    }
}

enum PhotoLibrary {
    private static func directory() throws -> URL {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "DrecoAppGroup") as? String,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else {
            throw LibraryError.unavailable
        }
        return container.appendingPathComponent("PhotoWidgets", isDirectory: true)
    }

    static func list() throws -> [PhotoDesign] {
        let folder = try directory()
        guard FileManager.default.fileExists(atPath: folder.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        return files.filter { $0.pathExtension == "plist" }
            .compactMap { try? PropertyListDecoder().decode(PhotoDesign.self, from: Data(contentsOf: $0)) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func read(_ id: UUID) -> PhotoDesign? {
        guard let folder = try? directory() else { return nil }
        let url = folder.appendingPathComponent(id.uuidString).appendingPathExtension("plist")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? PropertyListDecoder().decode(PhotoDesign.self, from: data)
    }

    static func save(_ design: PhotoDesign) throws {
        let folder = try directory()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        let url = folder.appendingPathComponent(design.id.uuidString).appendingPathExtension("plist")
        try encoder.encode(design).write(to: url, options: .atomic)
    }

    static func delete(_ id: UUID) throws {
        let url = try directory().appendingPathComponent(id.uuidString).appendingPathExtension("plist")
        try FileManager.default.removeItem(at: url)
    }

    enum LibraryError: LocalizedError {
        case unavailable

        var errorDescription: String? {
            "Fotoğraf paylaşımı açılamadı. Uygulama ve widget aynı App Group ile imzalanmalı."
        }
    }
}

struct PhotoFace: View {
    let image: UIImage?
    let caption: String
    let fill: Bool
    let shade: Bool

    init(_ design: PhotoDesign) {
        image = UIImage(data: design.photo)
        caption = design.caption
        fill = design.fill
        shade = design.shade
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottomLeading) {
                Color(red: 0.10, green: 0.11, blue: 0.13)
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: fill ? .fill : .fit)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else {
                    Image(systemName: "photo")
                        .font(.largeTitle.weight(.light))
                        .foregroundStyle(.white.opacity(0.5))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if shade || !caption.isEmpty {
                    LinearGradient(colors: [.clear, .black.opacity(shade ? 0.8 : 0.55)],
                                   startPoint: .center, endPoint: .bottom)
                }
                if !caption.isEmpty {
                    Text(caption)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .padding(14)
                }
            }
            .clipped()
        }
    }
}
