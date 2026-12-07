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
    @State private var wide = false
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

    init(design: PhotoDesign) {
        _design = State(initialValue: design)
        saved = !design.photo.isEmpty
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
        VStack(spacing: 22) {
            Group {
                if design.photo.isEmpty {
                    RoundedRectangle(cornerRadius: 24)
                        .strokeBorder(.white.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [5, 6]))
                        .overlay {
                            Image(systemName: "photo").font(.largeTitle.weight(.light))
                        }
                } else {
                    PhotoFace(design)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.2)) }
                }
            }
            .aspectRatio(wide ? 2.08 : 1, contentMode: .fit)
            .frame(maxWidth: wide ? 355 : 171)
            .frame(maxWidth: .infinity, minHeight: 171)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(design.photo.isEmpty ? "Önizleme için fotoğraf seç" : "Widget önizlemesi")

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    photoButton
                    Spacer(minLength: 2)
                    sizeMenu
                }
                VStack(alignment: .leading, spacing: 8) {
                    photoButton
                    sizeMenu
                }
            }
        }
        .padding(16)
        .padding(.top, 12)
        .background {
            if design.photo.isEmpty {
                EmptyPrint()
            } else {
                PhotoFace(design)
                    .blur(radius: 28, opaque: true)
                    .overlay(.black.opacity(0.35))
                    .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 30))
    }

    private var photoButton: some View {
        PhotosPicker(selection: $selection, matching: .images) {
            Label(design.photo.isEmpty ? "Fotoğraf seç" : "Fotoğrafı değiştir", systemImage: "photo.on.rectangle")
                .fixedSize(horizontal: false, vertical: true)
        }
        .studioButton()
    }

    private var sizeMenu: some View {
        Menu {
            Picker("Widget boyutu", selection: $wide) {
                Text("Küçük").tag(false)
                Text("Orta").tag(true)
            }
        } label: {
            Label(wide ? "Orta" : "Küçük", systemImage: wide ? "rectangle" : "square")
        }
        .studioButton()
        .accessibilityLabel("Widget boyutu")
        .accessibilityValue(wide ? "Orta" : "Küçük")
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
