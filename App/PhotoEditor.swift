import ImageIO
import PhotosUI
import SwiftUI
import UIKit
import WidgetKit

struct PhotoEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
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
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("Önizleme").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                        Spacer()
                        Menu {
                            Picker("Widget boyutu", selection: $wide) {
                                Text("Küçük").tag(false)
                                Text("Orta").tag(true)
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: wide ? "rectangle" : "square")
                                Text(wide ? "Orta" : "Küçük")
                                Image(systemName: "chevron.down").imageScale(.small)
                            }
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .studioGlass(radius: 22)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Widget boyutu")
                        .accessibilityValue(wide ? "Orta" : "Küçük")
                    }

                    Group {
                        if design.photo.isEmpty {
                            RoundedRectangle(cornerRadius: 26)
                                .fill(Color(white: 0.075))
                                .overlay {
                                    Image(systemName: "photo")
                                        .font(.system(size: 42, weight: .ultraLight))
                                        .foregroundStyle(.secondary)
                                }
                        } else {
                            PhotoFace(design)
                        }
                    }
                    .aspectRatio(wide ? 2.08 : 1, contentMode: .fit)
                    .frame(maxWidth: wide ? 355 : 171)
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                    .overlay { RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.22)) }
                    .frame(maxWidth: .infinity, minHeight: 178)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(design.photo.isEmpty ? "Önizleme için fotoğraf seç" : "Widget önizlemesi")

                    Divider().padding(.vertical, 4)
                    VStack(alignment: .leading, spacing: 16) {
                        Text(tool.rawValue)
                            .font(.title2.weight(.semibold))
                            .accessibilityAddTraits(.isHeader)
                        switch tool {
                        case .photo:
                            PhotosPicker(selection: $selection, matching: .images) {
                                HStack {
                                    Image(systemName: "photo.on.rectangle")
                                    Text(design.photo.isEmpty ? "Fotoğraf seç" : "Fotoğrafı değiştir")
                                    Spacer()
                                    Image(systemName: "chevron.right").imageScale(.small)
                                }
                                .font(.body.weight(.medium))
                                .padding(16)
                                .studioGlass(radius: 20, interactive: true)
                            }
                            .buttonStyle(.plain)
                            field("Tasarım adı", placeholder: "Fotoğraf", text: $design.title, focus: .title)
                            if saved {
                                Button("Tasarımı sil", systemImage: "trash", role: .destructive) { deleting = true }
                                    .tint(.red)
                                    .frame(minHeight: 44)
                            }
                        case .frame:
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Yerleşim").font(.subheadline.weight(.medium))
                                Picker("Yerleşim", selection: $design.fill) {
                                    Text("Doldur").tag(true)
                                    Text("Sığdır").tag(false)
                                }
                                .pickerStyle(.segmented)
                                Divider()
                                Toggle("Alt kısmı karart", isOn: $design.shade).tint(.gray)
                            }
                            .padding(16)
                            .background(Color(white: 0.075), in: RoundedRectangle(cornerRadius: 20))
                        case .text:
                            field("Fotoğraf üzerindeki yazı", placeholder: "Bir yazı ekle", text: $design.caption, focus: .caption)
                        }
                    }
                    if importing { ProgressView("Fotoğraf hazırlanıyor") }
                    if let error { Label(error, systemImage: "exclamationmark.circle").foregroundStyle(.red) }
                }
                .padding(22)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(saved ? "Tasarımı düzenle" : "Yeni tasarım")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { save() }.disabled(design.photo.isEmpty || importing)
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 2) {
                    ForEach(Tool.allCases, id: \.self) { item in
                        Button {
                            focusedField = nil
                            tool = item
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: item.symbol).font(.body.weight(.medium))
                                if !typeSize.isAccessibilitySize {
                                    Text(item.rawValue).font(.caption.weight(.semibold))
                                }
                            }
                            .foregroundStyle(tool == item ? Color.black : Color.white)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(tool == item ? Color.white : Color.clear, in: Capsule())
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(item.rawValue)
                        .accessibilityAddTraits(tool == item ? .isSelected : [])
                    }
                }
                .padding(5)
                .frame(maxWidth: 380)
                .studioGlass(radius: 32)
                .padding(.horizontal, 24)
                .padding(.vertical, 8)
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
