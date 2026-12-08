import CoreText
import SwiftUI

enum CaptionTypeface: String, CaseIterable, Codable {
    case system, rounded, serif, handwriting, script, marker

    var title: String {
        switch self {
        case .system: "Sistem"
        case .rounded: "Yuvarlak"
        case .serif: "Klasik"
        case .handwriting: "Not defteri"
        case .script: "El yazısı"
        case .marker: "Keçeli kalem"
        }
    }

    func font(_ size: CaptionSize) -> Font {
        switch self {
        case .system: size.font.weight(.semibold)
        case .rounded: .system(size: size.points, weight: .semibold, design: .rounded)
        case .serif: .system(size: size.points, weight: .semibold, design: .serif)
        case .handwriting: .custom("Noteworthy-Bold", size: size.points)
        case .script: .custom("SnellRoundhand", size: size.points)
        case .marker: .custom("MarkerFelt-Wide", size: size.points)
        }
    }
}

struct ImportedCaptionFont: Codable, Identifiable {
    static let maximumBytes = 2 * 1024 * 1024

    var id = UUID()
    let name: String
    let data: Data

    init?(data: Data) {
        guard data.count <= Self.maximumBytes,
              let face = Self.graphicsFont(data),
              let name = face.fullName else { return nil }
        self.name = name as String
        self.data = data
    }

    func font(size: CGFloat) -> Font? {
        guard data.count <= Self.maximumBytes, let graphics = Self.graphicsFont(data) else { return nil }
        return Font(CTFontCreateWithGraphicsFont(graphics, size, nil, nil))
    }

    private static func graphicsFont(_ data: Data) -> CGFont? {
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGFont(provider)
    }
}
