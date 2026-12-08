import SwiftUI
import UniformTypeIdentifiers

enum CaptionFontLibrary {
    private static func folder() throws -> URL {
        let support = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                  appropriateFor: nil, create: true)
        return support.appendingPathComponent("CaptionFonts", isDirectory: true)
    }

    static func list() throws -> [ImportedCaptionFont] {
        let directory = try folder()
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        return files.filter { $0.pathExtension == "plist" }.compactMap { url in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return try? PropertyListDecoder().decode(ImportedCaptionFont.self, from: data)
        }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func add(_ font: ImportedCaptionFont) throws {
        let directory = try folder()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(font).write(to: directory.appendingPathComponent(font.id.uuidString + ".plist"),
                                       options: .atomic)
    }
}

struct FontSettings: View {
    @State private var fonts: [ImportedCaptionFont] = []
    @State private var importing = false
    @State private var message: String?
    private let acceptedTypes = ["ttf", "otf"].compactMap { UTType(filenameExtension: $0) }

    var body: some View {
        List {
            Section {
                Button("Dosyalardan font ekle", systemImage: "plus.circle") { importing = true }
                if let message { Text(message).font(.footnote).foregroundStyle(.secondary) }
            } footer: {
                Text("TTF ve OTF dosyaları, en çok 2 MB.")
            }
            Section("Yüklenen fontlar") {
                if fonts.isEmpty {
                    Text("Henüz yüklenen font yok.").foregroundStyle(.secondary)
                }
                ForEach(fonts) { font in
                    Text(font.name).font(font.font(size: 18))
                }
            }
        }
        .navigationTitle("Yazı tipleri")
        .task { fonts = (try? CaptionFontLibrary.list()) ?? [] }
        .fileImporter(isPresented: $importing, allowedContentTypes: acceptedTypes) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize
                guard let size, size <= ImportedCaptionFont.maximumBytes,
                      let font = ImportedCaptionFont(data: try Data(contentsOf: url)) else {
                    message = "Font okunamadı. En çok 2 MB boyutunda geçerli bir TTF veya OTF seç."
                    return
                }
                if fonts.contains(where: { $0.data == font.data }) {
                    message = "Bu font zaten yüklü."
                    return
                }
                try CaptionFontLibrary.add(font)
                fonts = try CaptionFontLibrary.list()
                message = nil
            } catch {
                message = error.localizedDescription
            }
        }
    }
}
