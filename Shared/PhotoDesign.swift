import SwiftUI
import UIKit
import WidgetKit

enum PhotoSize: String, Codable, CaseIterable {
    case small, medium, large

    var title: String {
        switch self {
        case .small: "Küçük"
        case .medium: "Orta"
        case .large: "Büyük"
        }
    }

    var aspectRatio: CGFloat {
        switch self {
        case .small: 1
        case .medium: 2.08
        case .large: 0.96
        }
    }
}

enum CaptionPosition: String, Codable, CaseIterable {
    case leading, center, trailing

    var alignment: Alignment {
        switch self {
        case .leading: .leading
        case .center: .center
        case .trailing: .trailing
        }
    }
}

enum PhotoFilter: String, Codable, CaseIterable {
    case original, mono, vivid, faded

    var title: String {
        switch self {
        case .original: "Orijinal"
        case .mono: "Mono"
        case .vivid: "Canlı"
        case .faded: "Soluk"
        }
    }

    @ViewBuilder
    func apply<Content: View>(to image: Content) -> some View {
        switch self {
        case .original: image
        case .mono: image.saturation(0)
        case .vivid: image.saturation(1.4).contrast(1.12)
        case .faded: image.saturation(0.65).contrast(0.82)
        }
    }
}

enum CaptionSize: String, Codable, CaseIterable {
    case small, regular, large

    var points: CGFloat {
        switch self {
        case .small: 12
        case .regular: 15
        case .large: 22
        }
    }

    var font: Font {
        switch self {
        case .small: .caption
        case .regular: .subheadline
        case .large: .title2
        }
    }
}

struct PhotoDesign: Codable, Identifiable {
    var id = UUID()
    var title = ""
    var caption = ""
    var fill = true
    var shade = false
    var cropX: CGFloat?
    var cropY: CGFloat?
    var zoom: CGFloat?
    var photo = Data()
    var previewSize: PhotoSize?
    var captionPosition: CaptionPosition?
    var filter: PhotoFilter?
    var captionSize: CaptionSize?
    var captionTypeface: CaptionTypeface?
    var importedCaptionFont: ImportedCaptionFont?

    var name: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Fotoğraf" : title
    }
}

struct PhotoLibrary {
    let directory: URL
    let isShared: Bool
    var sharedFailure: String? = nil

    static var shared: Self? {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "DrecoAppGroup") as? String,
              let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else {
            return nil
        }
        return Self(directory: container.appendingPathComponent("PhotoWidgets", isDirectory: true), isShared: true)
    }

    static func studio() throws -> Self {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        var local = Self(directory: support.appendingPathComponent("PhotoWidgets", isDirectory: true),
                         isShared: false)
        guard let shared else { return local }
        do {
            try FileManager.default.createDirectory(at: shared.directory, withIntermediateDirectories: true)
        } catch {
            local.sharedFailure = error.localizedDescription
            return local
        }

        for design in try local.list() {
            try shared.save(design)
            try local.delete(design.id)
        }
        return shared
    }

    func list() throws -> [PhotoDesign] {
        try files().compactMap(decode)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func selections() throws -> [SavedPhoto] {
        try files().compactMap { url in
            decode(url).map { SavedPhoto(id: $0.id, name: $0.name) }
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func latest() -> PhotoDesign? {
        let urls = (try? files(keys: [.contentModificationDateKey])) ?? []
        var latestDesign: PhotoDesign?
        var latestDate = Date.distantPast
        for url in urls.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let values = try? url.resourceValues(forKeys: [.contentModificationDateKey])
            let date = values?.contentModificationDate ?? .distantPast
            if latestDesign == nil || date > latestDate, let design = decode(url) {
                latestDesign = design
                latestDate = date
            }
        }
        return latestDesign
    }

    private func files(keys: [URLResourceKey] = []) throws -> [URL] {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: keys)
            .filter { $0.pathExtension == "plist" }
    }

    private func decode(_ url: URL) -> PhotoDesign? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? PropertyListDecoder().decode(PhotoDesign.self, from: data)
    }

    func read(_ id: UUID) -> PhotoDesign? {
        decode(file(for: id))
    }

    func save(_ design: PhotoDesign) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(design).write(to: file(for: design.id), options: .atomic)
    }

    func delete(_ id: UUID) throws {
        try FileManager.default.removeItem(at: file(for: id))
    }

    private func file(for id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString).appendingPathExtension("plist")
    }
}

struct PhotoFace: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let crop: CGPoint
    let zoom: CGFloat
    let image: UIImage?
    let caption: String
    let fill: Bool
    let shade: Bool
    let position: CaptionPosition
    let filter: PhotoFilter
    let captionFont: Font
    let widgetCaption: ImportedCaptionFont?
    let captionSize: CaptionSize

    init(_ design: PhotoDesign, isWidget: Bool = false) {
        crop = CGPoint(x: min(1, max(-1, design.cropX ?? 0)), y: min(1, max(-1, design.cropY ?? 0)))
        zoom = min(3, max(1, design.zoom ?? 1))
        image = UIImage(data: design.photo)
        caption = design.caption
        fill = design.fill
        shade = design.shade
        position = design.captionPosition ?? .leading
        filter = design.filter ?? .original
        let size = design.captionSize ?? .regular
        captionSize = size
        widgetCaption = isWidget ? design.importedCaptionFont : nil
        let previewFont = isWidget ? nil : design.importedCaptionFont?.font(size: size.points)
        captionFont = previewFont ?? (design.captionTypeface ?? .system).font(size)
    }

    func travel(in box: CGSize) -> CGSize {
        guard let size = image?.size, size.width > 0, size.height > 0 else { return .zero }
        let x = box.width / size.width
        let y = box.height / size.height
        let scale = (fill ? max(x, y) : min(x, y)) * zoom
        return CGSize(width: abs(size.width * scale - box.width) / 2, height: abs(size.height * scale - box.height) / 2)
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottomLeading) {
                if renderingMode != .accented { Color.black }
                if let image {
                    let range = travel(in: geometry.size)
                    filter.apply(to: Image(uiImage: image)
                        .resizable()
                        .widgetAccentedRenderingMode(.accentedDesaturated)
                        .aspectRatio(contentMode: fill ? .fill : .fit))
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .scaleEffect(zoom)
                        .offset(x: crop.x * range.width, y: crop.y * range.height)
                        .frame(width: geometry.size.width, height: geometry.size.height)
                        .clipped()
                } else {
                    Image(systemName: "photo")
                        .font(.largeTitle.weight(.light))
                        .foregroundStyle(.white.opacity(0.5))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if renderingMode != .accented && (shade || !caption.isEmpty) {
                    LinearGradient(colors: [.clear, .black.opacity(shade ? 0.8 : 0.55)],
                                   startPoint: .center, endPoint: .bottom)
                }
                if !caption.isEmpty {
                    captionLayer(width: geometry.size.width - 28)
                        .padding(14)
                }
            }
            .clipped()
        }
    }

    @ViewBuilder
    private func captionLayer(width: CGFloat) -> some View {
        if let widgetCaption,
           let bitmap = widgetCaption.widgetImage(for: caption, size: captionSize.points,
                                                  width: width, position: position) {
            Image(uiImage: bitmap).accessibilityLabel(Text(caption))
        } else {
            Text(caption)
                .font(captionFont)
                .foregroundStyle(.white)
                .lineLimit(2)
                .multilineTextAlignment(position == .leading ? .leading : position == .trailing ? .trailing : .center)
                .frame(maxWidth: .infinity, alignment: position.alignment)
        }
    }
}
