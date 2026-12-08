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
    @State private var pinchStart: CGFloat?
    @State private var origin: CGPoint?
    @State private var picking = false
    @State private var fonts: [ImportedCaptionFont] = []
    private let saved: Bool

    private enum Field: Hashable { case title, caption }
    private enum Tool: String, CaseIterable {
        case photo = "Fotoğraf"
        case text = "Yazı"

        var symbol: String {
            switch self {
            case .photo: "photo"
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
            ScrollViewReader { scroll in
                VStack(spacing: 0) {
                    Picker("Düzenleme aracı", selection: $tool) {
                        ForEach(Tool.allCases, id: \.self) { item in
                            Label(item.rawValue, systemImage: item.symbol).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    editorContents
                }
                .background(.black)
                .onChange(of: tool) {
                    withAnimation(.easeInOut(duration: 0.2)) { scroll.scrollTo("preview", anchor: .top) }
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
                    Button("Kaydet") { save() }
                        .fontWeight(.semibold)
                        .disabled(design.photo.isEmpty || importing)
                }
            }
            .alert("Bu tasarım silinsin mi?", isPresented: $deleting) {
                Button("Vazgeç", role: .cancel) {}
                Button("Sil", role: .destructive) { delete() }
            }
            .task { fonts = (try? CaptionFontLibrary.list()) ?? [] }
            .task(id: selection) {
                guard let selection else { return }
                await importPhoto(selection)
            }
        }
    }

    private var editorContents: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                preview.id("preview")
                VStack(alignment: .leading, spacing: 14) {
                    switch tool {
                    case .photo:
                        field("Tasarım adı", placeholder: "Fotoğraf", text: $design.title, focus: .title)
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Fotoğraf filtresi").font(.headline)
                            Picker("Fotoğraf filtresi", selection: Binding(get: { design.filter ?? .original },
                                                                         set: { design.filter = $0 })) {
                                ForEach(PhotoFilter.allCases, id: \.self) { filter in
                                    Text(filter.title).tag(filter)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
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
                        fontMenu
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Yazı boyutu").font(.headline)
                            Picker("Yazı boyutu", selection: Binding(get: { design.captionSize ?? .regular },
                                                                    set: { design.captionSize = $0 })) {
                                Text("Küçük").tag(CaptionSize.small)
                                Text("Normal").tag(CaptionSize.regular)
                                Text("Büyük").tag(CaptionSize.large)
                            }
                            .pickerStyle(.segmented)
                        }
                        Picker("Yazı hizası", selection: Binding(get: { design.captionPosition ?? .leading },
                                                                set: { design.captionPosition = $0 })) {
                            Label("Sol", systemImage: "text.alignleft").tag(CaptionPosition.leading)
                            Label("Orta", systemImage: "text.aligncenter").tag(CaptionPosition.center)
                            Label("Sağ", systemImage: "text.alignright").tag(CaptionPosition.trailing)
                        }
                        .pickerStyle(.segmented)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if saved, tool == .photo {
                    Button("Tasarımı sil", systemImage: "trash", role: .destructive) { deleting = true }
                        .font(.subheadline)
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
            Group {
                EmptyPrint()
                    .aspectRatio(1.75, contentMode: .fit)
                    .overlay {
                        GeometryReader { area in
                            let height = area.size.height * (size == .small ? 0.76 : 0.91)
                            let width = min(area.size.width - 32, height * size.aspectRatio)
                            let frame = RoundedRectangle(cornerRadius: 21)
                            let face = PhotoFace(design)
                            ZStack {
                                if design.photo.isEmpty {
                                    Image(systemName: "photo.badge.plus")
                                        .font(.largeTitle.weight(.light))
                                } else {
                                    face
                                }
                            }
                            .frame(width: width, height: width / size.aspectRatio)
                            .clipShape(frame)
                            .overlay {
                                frame.strokeBorder(.white.opacity(0.55),
                                    style: StrokeStyle(lineWidth: 1, dash: design.photo.isEmpty ? [5, 5] : []))
                            }
                            .contentShape(Rectangle())
                            .highPriorityGesture(DragGesture(minimumDistance: 6, coordinateSpace: .global)
                                .onChanged { value in
                                    let start = origin ?? CGPoint(x: design.cropX ?? 0, y: design.cropY ?? 0)
                                    origin = start
                                    let range = face.travel(in: CGSize(width: width, height: width / size.aspectRatio))
                                    if range.width > 0.5 { design.cropX = min(1, max(-1, start.x + value.translation.width / range.width)) }
                                    if range.height > 0.5 { design.cropY = min(1, max(-1, start.y + value.translation.height / range.height)) }
                                }
                                .onEnded { _ in origin = nil }, including: design.photo.isEmpty ? .none : .all)
                            .simultaneousGesture(MagnifyGesture()
                                .onChanged { value in
                                    let start = pinchStart ?? design.zoom ?? 1
                                    pinchStart = start
                                    design.zoom = min(3, max(1, start * value.magnification))
                                }
                                .onEnded { _ in pinchStart = nil }, including: design.photo.isEmpty ? .none : .all)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .contentShape(Rectangle())
            }
            .onTapGesture { picking = true }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { picking = true }
            .photosPicker(isPresented: $picking, selection: $selection, matching: .images)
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

    private var fontMenu: some View {
        let name = design.importedCaptionFont?.name ?? (design.captionTypeface ?? .system).title
        return Menu {
            ForEach(CaptionTypeface.allCases, id: \.self) { typeface in
                Button {
                    design.captionTypeface = typeface
                    design.importedCaptionFont = nil
                } label: {
                    if design.importedCaptionFont == nil, (design.captionTypeface ?? .system) == typeface {
                        Label(typeface.title, systemImage: "checkmark")
                    } else {
                        Text(typeface.title)
                    }
                }
            }
            if !fonts.isEmpty {
                Section("Yüklenen fontlar") {
                    ForEach(fonts) { font in
                        Button {
                            design.importedCaptionFont = font
                        } label: {
                            if font.id == design.importedCaptionFont?.id {
                                Label(font.name, systemImage: "checkmark")
                            } else {
                                Text(font.name)
                            }
                        }
                    }
                }
            }
        } label: {
            HStack {
                Text("Yazı tipi")
                Spacer()
                Text(name).foregroundStyle(.secondary).lineLimit(1)
                Image(systemName: "chevron.up.chevron.down").font(.caption)
            }
            .padding(14)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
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
            design.cropX = nil
            design.cropY = nil
            design.zoom = nil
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
