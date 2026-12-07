import ImageIO
import PhotosUI
import SwiftUI
import UIKit
import WidgetKit

struct PhotoEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var design: PhotoDesign
    @State private var selection: PhotosPickerItem?
    @State private var error: String?
    @State private var deleting = false
    @State private var tool = Tool.photo
    @FocusState private var focusedField: Field?
    @State private var importing = false
    private let saved: Bool

    private enum Field: Hashable { case title, caption }
    private enum Tool: String, CaseIterable {
        case photo = "Fotoğraf"
        case frame = "Kadraj"
        case text = "Yazı"

        var symbol: String {
            switch self {
            case .photo: "photo"
            case .frame: "crop"
            case .text: "textformat"
            }
        }
    }

    init(design: PhotoDesign, saved: Bool) {
        _design = State(initialValue: design)
        self.saved = saved
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $tool) {
                ForEach(Tool.allCases, id: \.self) { item in
                    Tab(item.rawValue, systemImage: item.symbol, value: item) {
                        page(item)
                    }
                }
            }
            .onChange(of: tool) { focusedField = nil }
            .navigationTitle(saved ? "Tasarımı düzenle" : "Yeni tasarım")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet", systemImage: "checkmark") { save() }
                        .disabled(design.photo.isEmpty || importing)
                }
            }
            .confirmationDialog("Bu tasarım silinsin mi?", isPresented: $deleting, titleVisibility: .visible) {
                Button("Sil", role: .destructive) { delete() }
            }
            .task(id: selection) {
                guard let selection else { return }
                await importPhoto(selection)
            }
        }
    }

    private func page(_ item: Tool) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                preview
                switch item {
                case .photo:
                    field("Tasarım adı", placeholder: "Fotoğraf", text: $design.title, focus: .title)
                    if saved {
                        Button("Tasarımı sil", systemImage: "trash", role: .destructive) { deleting = true }
                            .studioButton()
                    }
                case .frame:
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Yerleşim").font(.headline)
                        Picker("Yerleşim", selection: $design.fill) {
                            Text("Doldur").tag(true)
                            Text("Sığdır").tag(false)
                        }
                        .pickerStyle(.segmented)
                        Toggle("Alt kısmı karart", isOn: $design.shade)
                    }
                    .padding(.horizontal, 4)
                case .text:
                    field("Fotoğraf üzerindeki yazı", placeholder: "Bir yazı ekle", text: $design.caption, focus: .caption)
                    Picker("Yazı hizası", selection: Binding(get: { design.captionPosition ?? .leading },
                                                            set: { design.captionPosition = $0 })) {
                        Label("Sol", systemImage: "text.alignleft").tag(CaptionPosition.leading)
                        Label("Orta", systemImage: "text.aligncenter").tag(CaptionPosition.center)
                        Label("Sağ", systemImage: "text.alignright").tag(CaptionPosition.trailing)
                    }
                    .pickerStyle(.segmented)
                }
                if importing { ProgressView("Fotoğraf hazırlanıyor") }
                if let error { Label(error, systemImage: "exclamationmark.circle").foregroundStyle(.red) }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.black)
    }

    private var preview: some View {
        let size = design.previewSize ?? .small
        return VStack(spacing: 16) {
            PhotosPicker(selection: $selection, matching: .images) {
                ZStack {
                    if design.photo.isEmpty {
                        EmptyPrint()
                        VStack(spacing: 10) {
                            Image(systemName: "photo.badge.plus")
                                .font(.system(size: 32, weight: .light))
                            Text("Fotoğraf eklemek için dokun").font(.footnote.weight(.medium))
                                .multilineTextAlignment(.center)
                        }
                        .padding(12)
                    } else {
                        PhotoFace(design)
                    }
                }
                .aspectRatio(size.aspectRatio, contentMode: .fit)
                .frame(maxWidth: size == .small ? 171 : 355)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.19)) }
                .contentShape(RoundedRectangle(cornerRadius: 24))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(design.photo.isEmpty ? "Fotoğraf ekle" : "Fotoğrafı değiştir")
            .frame(maxWidth: .infinity)

            Picker("Önizleme boyutu", selection: Binding(get: { design.previewSize ?? .small },
                                                        set: { design.previewSize = $0 })) {
                ForEach(PhotoSize.allCases, id: \.self) { size in
                    Text(size.title).tag(size)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private func field(_ label: String, placeholder: String, text: Binding<String>, focus: Field) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
            TextField(placeholder, text: text)
                .accessibilityLabel(label)
                .focused($focusedField, equals: focus)
                .submitLabel(.done)
                .onSubmit { focusedField = nil }
        }
        .padding(16)
        .background(Color(white: 0.075), in: RoundedRectangle(cornerRadius: 20))
    }

    private func importPhoto(_ item: PhotosPickerItem) async {
        importing = true
        error = nil
        defer { if selection == item { importing = false } }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let resized = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                      kCGImageSourceCreateThumbnailFromImageAlways: true,
                      kCGImageSourceCreateThumbnailWithTransform: true,
                      kCGImageSourceThumbnailMaxPixelSize: 1100
                  ] as CFDictionary),
                  let jpeg = UIImage(cgImage: resized).jpegData(compressionQuality: 0.87) else {
                if !Task.isCancelled { error = "Bu fotoğraf açılamadı. Başka bir fotoğraf seç." }
                return
            }
            guard !Task.isCancelled else { return }
            design.photo = jpeg
        } catch {
            if !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func save() {
        do {
            let library = try PhotoLibrary.studio()
            try library.save(design)
            if library.isShared { WidgetCenter.shared.reloadTimelines(ofKind: "DrecoPhoto") }
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func delete() {
        do {
            let library = try PhotoLibrary.studio()
            try library.delete(design.id)
            if library.isShared { WidgetCenter.shared.reloadTimelines(ofKind: "DrecoPhoto") }
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
