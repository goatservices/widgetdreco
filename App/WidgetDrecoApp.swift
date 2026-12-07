import SwiftUI

@main
struct WidgetDrecoApp: App {
    var body: some Scene {
        WindowGroup {
            StudioView()
                .preferredColorScheme(.dark)
                .tint(.white)
        }
    }
}

private struct StudioView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var designs: [PhotoDesign] = []
    @State private var draft: PhotoDesign?
    @State private var error: String?
    @State private var showingHelp = false
    @State private var localOnly = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if let error {
                        Label(error, systemImage: "exclamationmark.circle")
                    }
                    if localOnly {
                        Label("Tasarımlar bu cihazda saklanıyor. Ana Ekrana aktarmak için ortak App Group imzası gerekiyor.",
                              systemImage: "iphone")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    if designs.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            EmptyPrint()
                                .aspectRatio(1.55, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 30))
                                .overlay(alignment: .bottomLeading) {
                                    Button("Yeni tasarım", systemImage: "plus") { draft = PhotoDesign() }
                                        .studioButton()
                                        .padding(16)
                                }
                            Text("İlk fotoğraf widget’ın")
                                .font(.title2.weight(.semibold))
                            Text("Bir fotoğraf seç, kadrajını ayarla ve Ana Ekranına ekle.")
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Tasarımlarım").font(.headline)
                            Spacer()
                            Text(designs.count, format: .number)
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement(children: .combine)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 144),
                                                     spacing: 14)], alignment: .leading, spacing: 22) {
                            ForEach(designs) { design in
                                VStack(alignment: .leading, spacing: 8) {
                                    PhotoFace(design)
                                        .aspectRatio(1, contentMode: .fit)
                                        .clipShape(RoundedRectangle(cornerRadius: 24))
                                        .accessibilityHidden(true)
                                        .onTapGesture { draft = design }
                                        .overlay(alignment: .bottomTrailing) {
                                            Button("Düzenle", systemImage: "pencil") { draft = design }
                                                .labelStyle(.iconOnly)
                                                .studioButton()
                                                .accessibilityLabel("\(design.name) tasarımını düzenle")
                                                .padding(8)
                                        }
                                    Text(design.name)
                                        .font(.subheadline.weight(.medium))
                                        .lineLimit(2)
                                        .onTapGesture { draft = design }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Stüdyo")
            .toolbar {
                if !designs.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Yeni tasarım", systemImage: "plus") { draft = PhotoDesign() }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Yeni tasarım", systemImage: "plus") { draft = PhotoDesign() }
                        Button("Ana Ekrana ekleme", systemImage: "square.grid.2x2") { showingHelp = true }
                    } label: {
                        Image(systemName: "ellipsis")
                    }
                    .accessibilityLabel("Stüdyo menüsü")
                }
            }
        }
        .task { reload() }
        .sheet(item: $draft, onDismiss: reload) { design in
            PhotoEditor(design: design)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingHelp) {
            StudioGuide()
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
private struct StudioGuide: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    step("plus", "Widget galerisini aç", "Ana Ekranda boş bir alana basılı tut. Düzenle’ye, ardından Widget Ekle’ye dokun.")
                    step("rectangle.on.rectangle", "Fotoğraf widget’ını ekle", "Dreco’nun Fotoğraf widget’ını bul. Boyutu seç ve Widget Ekle’ye dokun.")
                    step("slider.horizontal.3", "Tasarımını seç", "Widget’a basılı tut. Widget’ı Düzenle menüsünde Tasarım’a dokun ve kaydını seç.")
                }
                .padding(22)
            }
            .navigationTitle("Ana Ekrana ekleme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kapat", systemImage: "xmark") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func step(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .frame(width: 44, height: 44)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
