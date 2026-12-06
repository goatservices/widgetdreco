import ImageIO
import PhotosUI
import SwiftUI
import UIKit
import UIKit
import UIKit
import UIKit
import UIKit
import WidgetKit

private enum StudioPalette {
    static let canvas = Color(red: 0.035, green: 0.039, blue: 0.047)
    static let surface = Color(red: 0.067, green: 0.071, blue: 0.086)
    static let text = Color(red: 0.92, green: 0.93, blue: 0.96)
    static let secondary = Color(red: 0.60, green: 0.62, blue: 0.69)
    static let accent = Color(red: 0.74, green: 0.72, blue: 0.96)
}

private struct StudioPanel: ViewModifier {
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .background(StudioPalette.surface, in: RoundedRectangle(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(.white.opacity(0.07))
                    .allowsHitTesting(false)
            }
    }
}

@main
struct WidgetDrecoApp: App {
    var body: some Scene {
        WindowGroup {
            StudioView()
                .preferredColorScheme(.dark)
                .tint(StudioPalette.accent)
        }
    }
}

private struct StudioView: View {
    @State private var designs: [PhotoDesign] = []
    @State private var draft: PhotoDesign?
    @State private var error: String?
    @State private var showingHelp = false
    @State private var localOnly = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(spacing: 15) {
                        Button {
                            draft = PhotoDesign()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(RadialGradient(colors: [StudioPalette.accent.opacity(0.16), .clear],
                                                         center: .center, startRadius: 6, endRadius: 57))
                                Circle().strokeBorder(StudioPalette.accent.opacity(0.14)).padding(4)
                                Circle().strokeBorder(StudioPalette.accent.opacity(0.29)).padding(14)
                                Circle().fill(.white.opacity(0.055)).padding(21)
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 31, weight: .light))
                                    .foregroundStyle(StudioPalette.accent)
                            }
                            .frame(width: 108, height: 108)
                            .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Yeni fotoğraf widget’ı")

                        Text("Widget Stüdyosu")
                            .font(.system(.title2, design: .rounded, weight: .semibold))
                            .foregroundStyle(StudioPalette.text)
                            .accessibilityAddTraits(.isHeader)
                        Text("Fotoğraflarından Ana Ekran widget’ları oluştur.")
                            .font(.subheadline)
                            .foregroundStyle(StudioPalette.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .padding(.horizontal, 18)
                    .modifier(StudioPanel())

                    if localOnly {
                        Label("Tasarımlar bu cihazda saklanıyor. Ana Ekrana aktarmak için ortak App Group imzası gerekiyor.",
                              systemImage: "iphone")
                            .font(.footnote)
                            .foregroundStyle(StudioPalette.secondary)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .modifier(StudioPanel(radius: 14))
                    }

                    Text("Tasarımlarım")
                        .font(.system(.title2, design: .rounded, weight: .semibold))
                        .accessibilityAddTraits(.isHeader)
                    if designs.isEmpty {
                        Text("Kaydettiğin fotoğraf tasarımları burada görünür.")
                            .foregroundStyle(StudioPalette.secondary)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 14)], spacing: 16) {
                            ForEach(designs) { design in
                                Button {
                                    draft = design
                                } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        PhotoFace(design)
                                            .aspectRatio(1, contentMode: .fit)
                                            .clipShape(RoundedRectangle(cornerRadius: 19))
                                            .accessibilityHidden(true)
                                        Text(design.name)
                                            .font(.subheadline.weight(.semibold))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8)
                                    .modifier(StudioPanel(radius: 20))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(22)
            }
            .background(StudioPalette.canvas.ignoresSafeArea())
            .navigationTitle("Dreco")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Ana Ekrana ekleme", systemImage: "questionmark.circle") {
                    showingHelp = true
                }
            }
        }
        .task { reload() }
        .sheet(item: $draft, onDismiss: reload) { design in
            PhotoEditor(design: design)
        }
        .alert("Ana Ekrana ekleme", isPresented: $showingHelp) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text("Ana Ekrana basılı tutup Düzenle → Widget Ekle’yi aç. Dreco’nun Fotoğraf widget’ını ekle. Birden fazla tasarımın varsa widget’a basılı tutup Widget’ı Düzenle → Tasarım menüsünden seç.")
        }
        .safeAreaInset(edge: .bottom) {
            if let error {
                Text(error)
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.regularMaterial)
            }
        }
    }

    private func reload() {
        do {
            let library = try PhotoLibrary.studio()
            designs = try library.list()
            localOnly = !library.isShared
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct PhotoEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var design: PhotoDesign
    @State private var selection: PhotosPickerItem?
    @State private var error: String?
    @State private var deleting = false
    @State private var wide = false
    private enum Field: Hashable { case title, caption }
    @FocusState private var focusedField: Field?
    @State private var importing = false
    private let saved: Bool

    init(design: PhotoDesign) {
        _design = State(initialValue: design)
        saved = !design.photo.isEmpty
    }

    var body: some View {
        NavigationStack {
            editorContent
                .navigationTitle(saved ? "Tasarımı Düzenle" : "Yeni Tasarım")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Vazgeç") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Kaydet") { save() }
                            .fontWeight(.semibold)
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

    private var editorContent: some View {
        ScrollViewReader { scroll in
            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    sizeButton("Küçük", isWide: false, scroll: scroll)
                    sizeButton("Orta", isWide: true, scroll: scroll)
                }
                .padding(4)
                .modifier(StudioPanel(radius: 13))
                .padding(.horizontal, 22)
                .padding(.vertical, 8)
                .background(StudioPalette.canvas)

                editorScrollView
            }
        }
    }

    private var editorScrollView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                PhotoFace(design)
                    .frame(maxWidth: wide ? 360 : 176)
                    .frame(height: 176)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .frame(maxWidth: .infinity)
                    .accessibilityLabel("Widget önizlemesi")
                    .id("photo-preview")

                PhotosPicker(selection: $selection, matching: .images) {
                    Label(design.photo.isEmpty ? "Fotoğraf Seç" : "Fotoğrafı Değiştir",
                          systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                if importing { ProgressView("Fotoğraf hazırlanıyor") }

                VStack(alignment: .leading, spacing: 16) {
                    VStack(spacing: 10) {
                        TextField("Tasarım adı", text: $design.title)
                            .focused($focusedField, equals: .title)
                        TextField("Fotoğraf üzerindeki yazı", text: $design.caption)
                            .focused($focusedField, equals: .caption)
                    }
                    .textFieldStyle(.roundedBorder)
                    Picker("Yerleşim", selection: $design.fill) {
                        Text("Doldur").tag(true)
                        Text("Sığdır").tag(false)
                    }
                    .pickerStyle(.segmented)
                    Toggle("Alt kısmı karart", isOn: $design.shade)
                }
                .padding(18)
                .modifier(StudioPanel())

                if let error {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
                if saved {
                    Button("Tasarımı Sil", role: .destructive) { deleting = true }
                }
            }
            .padding(22)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(StudioPalette.canvas.ignoresSafeArea())
    }

    private func sizeButton(_ title: String, isWide: Bool, scroll: ScrollViewProxy) -> some View {
        let selected = wide == isWide
        return Button {
            focusedField = nil
            withAnimation(.easeInOut(duration: 0.2)) {
                wide = isWide
                scroll.scrollTo("photo-preview", anchor: .top)
            }
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? StudioPalette.accent : StudioPalette.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected ? StudioPalette.accent.opacity(0.15) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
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
