import SwiftUI
import WidgetKit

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
    @Environment(\.scenePhase) private var scenePhase
    @State private var designs: [PhotoDesign] = []
    @State private var draft: PhotoDesign?
    @State private var error: String?
    @State private var showingHelp = false
    @State private var localOnly = false
    @State private var search = ""
    @State private var homeWidgetCount: Int?

    private var homeWidgetSummary: String {
        guard let count = homeWidgetCount, count > 0 else { return "Fotoğraf widget’ı nasıl eklenir?" }
        return "\(count) fotoğraf widget’ı ekli"
    }

    private var matches: [PhotoDesign] {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return term.isEmpty ? designs : designs.filter {
            $0.name.localizedStandardContains(term) || $0.caption.localizedStandardContains(term)
        }
    }

    var body: some View {
        let visibleDesigns = matches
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
                    Button { showingHelp = true } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "rectangle.grid.2x2")
                                .font(.title2.weight(.light))
                                .frame(width: 42, height: 48)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Ana Ekran").font(.headline)
                                Text(homeWidgetSummary)
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .background(Color(white: 0.07), in: RoundedRectangle(cornerRadius: 22))
                    }
                    .buttonStyle(.plain)
                    HStack(alignment: .firstTextBaseline) {
                        Text("Widgetlarım").font(.title2.bold())
                        Spacer()
                        Text(visibleDesigns.count, format: .number)
                            .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .padding(.top, 8)
                    if designs.isEmpty {
                        ContentUnavailableView("Henüz widget yok", systemImage: "photo.stack",
                                               description: Text("İlk tasarımını sağ üstteki + ile oluştur."))
                    } else if visibleDesigns.isEmpty {
                        ContentUnavailableView.search(text: search)
                    } else {
                        LazyVGrid(columns: visibleDesigns.count == 1 ? [GridItem(.flexible())] :
                                    [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 145), spacing: 14)],
                                  alignment: .leading, spacing: 18) {
                            ForEach(visibleDesigns) { design in
                                VStack(alignment: .leading, spacing: 8) {
                                    Button { draft = design } label: {
                                        PhotoFace(design)
                                            .aspectRatio(visibleDesigns.count == 1 ? 1.8 : 1, contentMode: .fit)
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
                                            Image(systemName: "ellipsis")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(.secondary)
                                                .frame(width: 44, height: 44)
                                                .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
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
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .automatic),
                        prompt: "Ad veya yazıya göre ara")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Yeni tasarım", systemImage: "plus") { draft = PhotoDesign() }
                }
            }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            reload()
            WidgetCenter.shared.getCurrentConfigurations { result in
                let count = try? result.get().filter { $0.kind == "DrecoPhoto" }.count
                DispatchQueue.main.async { homeWidgetCount = count }
            }
        }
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
