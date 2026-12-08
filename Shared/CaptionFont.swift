import CoreText
import SwiftUI
import UIKit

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
        coreTextFont(size: size).map { Font($0) }
    }

    private func coreTextFont(size: CGFloat) -> CTFont? {
        guard data.count <= Self.maximumBytes, let graphics = Self.graphicsFont(data) else { return nil }
        return CTFontCreateWithGraphicsFont(graphics, size, nil, nil)
    }

    // WidgetKit archives the image without needing to resolve the imported font again.
    func widgetImage(for text: String, size: CGFloat, width: CGFloat, position: CaptionPosition) -> UIImage? {
        guard width.isFinite, width > 1, let font = coreTextFont(size: size) else { return nil }
        let width = min(width, 512)
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): UIColor.white.cgColor,
        ]
        let caption = NSAttributedString(string: text, attributes: attributes)
        let typesetter = CTTypesetterCreateWithAttributedString(caption)
        let ellipsis = CTLineCreateWithAttributedString(NSAttributedString(string: "…", attributes: attributes))
        var lines: [CTLine] = []
        var cursor = 0
        while lines.count < 2, cursor < caption.length {
            let count = CTTypesetterSuggestLineBreak(typesetter, cursor, Double(width))
            let end = cursor + count
            if lines.count == 1, end < caption.length {
                let rest = caption.attributedSubstring(from: NSRange(location: cursor, length: caption.length - cursor))
                let last = CTLineCreateWithAttributedString(rest)
                lines.append(CTLineCreateTruncatedLine(last, Double(width), .end, ellipsis) ?? ellipsis)
                break
            }
            guard count > 0 else { break }
            lines.append(CTTypesetterCreateLine(typesetter, CFRange(location: cursor, length: count)))
            cursor = end
        }
        guard !lines.isEmpty else { return nil }

        let ascent = CTFontGetAscent(font)
        let descent = CTFontGetDescent(font)
        let lineHeight = ceil(ascent + descent + max(0, CTFontGetLeading(font)))
        let height = lineHeight * CGFloat(lines.count) + 4
        let flush: CGFloat
        switch position {
        case .leading: flush = 0
        case .center: flush = 0.5
        case .trailing: flush = 1
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            let graphics = context.cgContext
            graphics.translateBy(x: 0, y: height)
            graphics.scaleBy(x: 1, y: -1)
            graphics.textMatrix = .identity
            for (index, line) in lines.enumerated() {
                let x = CTLineGetPenOffsetForFlush(line, flush, Double(width))
                let y = height - 2 - ascent - CGFloat(index) * lineHeight
                graphics.textPosition = CGPoint(x: x, y: y)
                CTLineDraw(line, graphics)
            }
        }
    }

    private static func graphicsFont(_ data: Data) -> CGFont? {
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGFont(provider)
    }
}
