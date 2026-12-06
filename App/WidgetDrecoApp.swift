import ImageIO
import PhotosUI
import SwiftUI
import UIKit
import WidgetKit

private let accent = Color(red: 0.77, green: 0.98, blue: 0.55)
private let surface = Color(red: 0.11, green: 0.12, blue: 0.14)

@main
struct WidgetDrecoApp: App {
    var body: some Scene {
        WindowGroup {
            StudioView()
                .preferredColorScheme(.dark)
                .tint(accent)
        }
    }
}

private struct StudioView: View {
    @State private var designs: [PhotoDesign] = []
    @State private var draft: PhotoDesign?
    @State private var error: String?
    @State private var showingHelp = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("Widget Stüdyosu")
                            .font(.system(size: 40, weight: .semibold, design: .rounded))
                            .accessibilityAddTraits(.isHeader)
                        Text("Fotoğraflarından Ana Ekran widget’ları oluştur.")
                            .foregroundStyle(.secondary)
                        Button {
                            draft = PhotoDesign()
                        } label: {
                            Label("Yeni fotoğraf widget’ı", systemImage: "plus")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(accent, in: RoundedRectangle(cornerRadius: 15))
                                .foregroundStyle(.black)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 12)
                    }
                    .padding(22)
                    .background(surface, in: RoundedRectangle(cornerRadius: 25))

                    Text("Tasarımlarım")
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    if designs.isEmpty {
                        Text("Kaydettiğin fotoğraf tasarımları burada görünür.")
                            .foregroundStyle(.secondary)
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
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(22)
            }
            .background(Color(red: 0.06, green: 0.07, blue: 0.08).ignoresSafeArea())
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
            designs = try PhotoLibrary.list()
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
    @State private var importing = false
    private let saved: Bool

    init(design: PhotoDesign) {
        _design = State(initialValue: design)
        saved = !design.photo.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("Önizleme boyutu", selection: $wide) {
                        Text("Küçük").tag(false)
                        Text("Orta").tag(true)
                    }
                    .pickerStyle(.segmented)

                    PhotoFace(design)
                        .frame(maxWidth: wide ? 360 : 176)
                        .frame(height: 176)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("Widget önizlemesi")

                    PhotosPicker(selection: $selection, matching: .images) {
                        Label(design.photo.isEmpty ? "Fotoğraf Seç" : "Fotoğrafı Değiştir",
                              systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                    if importing { ProgressView("Fotoğraf hazırlanıyor") }

                    VStack(alignment: .leading, spacing: 16) {
                        TextField("Tasarım adı", text: $design.title)
                            .textFieldStyle(.roundedBorder)
                        TextField("Fotoğraf üzerindeki yazı", text: $design.caption)
                            .textFieldStyle(.roundedBorder)
                        Picker("Yerleşim", selection: $design.fill) {
                            Text("Doldur").tag(true)
                            Text("Sığdır").tag(false)
                        }
                        .pickerStyle(.segmented)
                        Toggle("Alt kısmı karart", isOn: $design.shade)
                    }
                    .padding(18)
                    .background(surface, in: RoundedRectangle(cornerRadius: 22))

                    if let error {
                        Text(error).font(.footnote).foregroundStyle(.red)
                    }
                    if saved {
                        Button("Tasarımı Sil", role: .destructive) { deleting = true }
                    }
                }
                .padding(22)
            }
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
            try PhotoLibrary.save(design)
            WidgetCenter.shared.reloadTimelines(ofKind: "DrecoPhoto")
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func delete() {
        do {
            try PhotoLibrary.delete(design.id)
            WidgetCenter.shared.reloadTimelines(ofKind: "DrecoPhoto")
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
