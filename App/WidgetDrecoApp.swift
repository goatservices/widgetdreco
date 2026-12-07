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
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Yeni tasarım").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(PhotoSize.allCases, id: \.self) { size in
                                Button {
                                    draft = PhotoDesign(previewSize: size)
                                } label: {
                                    VStack(spacing: 12) {
                                        ZStack(alignment: .bottomLeading) {
                                            RoundedRectangle(cornerRadius: 5)
                                                .fill(.white.opacity(0.12))
                                            RoundedRectangle(cornerRadius: 5)
                                                .strokeBorder(.white.opacity(0.55))
                                            Image(systemName: "plus")
                                                .font(.system(size: 10, weight: .semibold))
                                                .padding(4)
                                        }
                                        .frame(width: size == .small ? 23 : 37,
                                               height: size == .large ? 38 : 23)
                                        .frame(height: 40, alignment: .bottom)
                                        Text(size.title).font(.subheadline.weight(.semibold))
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 86)
                                }
                                .studioButton()
                                .buttonBorderShape(.roundedRectangle(radius: 22))
                                .accessibilityLabel("\(size.title) widget oluştur")
                            }
                        }
                    }
                    HStack(alignment: .firstTextBaseline) {
                        Text("Widgetlarım").font(.title2.bold())
                        Spacer()
                        Text(designs.count, format: .number)
                            .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .padding(.top, 8)
                    if designs.isEmpty {
                        Text("Bir boyut seçip ilk widget’ını oluştur. Kaydettiğin tasarımlar burada görünür.")
                            .font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 145),
                                                     spacing: 14)], alignment: .leading, spacing: 18) {
                            ForEach(designs) { design in
                                VStack(alignment: .leading, spacing: 8) {
                                    Button { draft = design } label: {
                                        PhotoFace(design)
                                            .aspectRatio(1, contentMode: .fit)
                                            .clipShape(RoundedRectangle(cornerRadius: 22))
                                            .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.14)) }
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(design.name) tasarımını düzenle")
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(design.name).font(.headline).lineLimit(2)
                                            Text((design.previewSize ?? .small).title)
                                                .font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer(minLength: 0)
                                        Menu {
                                            Button("Düzenle", systemImage: "pencil") { draft = design }
                                            Button("Kopyasını oluştur", systemImage: "plus.square.on.square") {
                                                var copy = design
                                                copy.id = UUID()
                                                copy.title = "\(design.name) (kopya)"
                                                draft = copy
                                            }
                                        } label: {
                                            Image(systemName: "ellipsis").frame(minWidth: 32, minHeight: 36)
                                        }
                                        .studioButton()
                                        .controlSize(.small)
                                        .accessibilityLabel("\(design.name) seçenekleri")
                                    }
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
            PhotoEditor(design: design, saved: designs.contains { $0.id == design.id })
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
