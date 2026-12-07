import SwiftUI
import WidgetKit
import WebKit
import UniformTypeIdentifiers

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
    @Environment(\.scenePhase) private var scenePhase
    @State private var designs: [PhotoDesign] = []
    @State private var draft: PhotoDesign?
    @State private var error: String?
    @State private var showingPlayer = false
    @State private var showingHelp = false
    @State private var localOnly = false
    @State private var search = ""
    @State private var homeWidgetCount: Int?

    @State private var iconName = UIApplication.shared.alternateIconName
    @State private var exporting = false
    @State private var importing = false
    @State private var backupMessage: String?
    @State private var iconError: String?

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
        TabView {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        if let error { Label(error, systemImage: "exclamationmark.circle") }
                        if designs.isEmpty {
                            ContentUnavailableView("Henüz widget yok", systemImage: "photo.stack",
                                                   description: Text("İlk tasarımını sağ üstteki + ile oluştur."))
                        } else if visibleDesigns.isEmpty {
                            ContentUnavailableView.search(text: search)
                        }
                        ForEach(PhotoSize.allCases, id: \.self) { size in
                            let items = visibleDesigns.filter { ($0.previewSize ?? .small) == size }
                            if !items.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("\(size.title) widget’lar")
                                        .font(.headline).foregroundStyle(.secondary)
                                        .padding(.horizontal, 16)
                                    ScrollView(.horizontal) {
                                        LazyHStack(alignment: .top, spacing: 12) {
                                            ForEach(items) { design in
                                                Button { draft = design } label: {
                                                    VStack(spacing: 8) {
                                                        Color.black.aspectRatio(size.aspectRatio, contentMode: .fit)
                                                            .overlay { PhotoFace(design) }
                                                            .clipShape(RoundedRectangle(cornerRadius: 18))
                                                            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.14)) }
                                                        Text(design.name).font(.caption.weight(.semibold)).lineLimit(2)
                                                    }
                                                }
                                                .buttonStyle(.plain)
                                                .containerRelativeFrame(.horizontal, count: 6, span: size == .small ? 2 : size == .medium ? 4 : 3, spacing: 12)
                                                .accessibilityLabel(design.name)
                                                .contextMenu {
                                                    Button("Düzenle", systemImage: "pencil") { draft = design }
                                                    Button("Kopyasını oluştur", systemImage: "plus.square.on.square") {
                                                        var copy = design
                                                        copy.id = UUID()
                                                        copy.title = "\(design.name) (kopya)"
                                                        draft = copy
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    .contentMargins(.horizontal, 16, for: .scrollContent)
                                    .scrollIndicators(.hidden)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 12)
                }
                .background(Color.black)
                .navigationBarTitleDisplayMode(.inline)
                .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .automatic), prompt: "Ad veya yazıya göre ara")
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Button("by player for players") { showingPlayer = true }.font(.custom("SnellRoundhand", size: 18, relativeTo: .footnote))
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Yeni tasarım", systemImage: "plus") { draft = PhotoDesign() }
                            .tint(.white)
                    }
                }
            }
            .tabItem { Label("Widgets", systemImage: "square.grid.2x2") }
            NavigationStack {
                List {
                    Section {
                        NavigationLink {
                            List {
                                ForEach(["Cam", "Buz mavisi", "Klasik mavi"], id: \.self) { title in
                                    let name: String? = title == "Cam" ? nil : title == "Buz mavisi" ? "Silver" : "Classic"
                                    Button {
                                        UIApplication.shared.setAlternateIconName(name) { failure in
                                            DispatchQueue.main.async {
                                                iconName = UIApplication.shared.alternateIconName
                                                iconError = failure?.localizedDescription
                                            }
                                        }
                                    } label: {
                                        HStack {
                                            Image("Preview" + (name ?? "AppIcon")).resizable().frame(width: 56, height: 56)
                                                .clipShape(RoundedRectangle(cornerRadius: 13)).accessibilityHidden(true)
                                            Text(title)
                                            Spacer()
                                            if iconName == name { Image(systemName: "checkmark") }
                                        }
                                    }
                                }
                                if let iconError { Text(iconError) }
                            }
                            .navigationTitle("Uygulama simgesi")
                        } label: { Label("Uygulama simgesi", systemImage: "app") }
                        NavigationLink {
                            List(designs) { design in
                                Button { draft = design } label: {
                                    HStack {
                                        PhotoFace(design)
                                            .aspectRatio((design.previewSize ?? .small).aspectRatio, contentMode: .fit)
                                            .frame(height: 42)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .frame(width: 88)
                                        Text(design.name)
                                    }
                                }
                            }
                            .overlay { if designs.isEmpty { ContentUnavailableView("Henüz widget yok", systemImage: "photo.stack") } }
                            .navigationTitle("Widget yönetimi")
                        } label: { Label("Widget yönetimi", systemImage: "rectangle.3.group") }
                    }
                    Section("Widget’lar") {
                        Button { showingHelp = true } label: {
                            Label(homeWidgetSummary, systemImage: "questionmark.circle")
                        }
                    }
                    Section("Yedekleme") {
                        Button { exporting = true } label: { Label("Widget’ları dışa aktar", systemImage: "square.and.arrow.up") }
                            .disabled(designs.isEmpty)
                        Button { importing = true } label: { Label("Yedekten içe aktar", systemImage: "square.and.arrow.down") }
                        if let backupMessage { Text(backupMessage).font(.footnote) }
                    }
                    if localOnly {
                        Text("Tasarımlar bu cihazda saklanıyor. Ana Ekrana aktarmak için ortak App Group imzası gerekiyor.")
                            .font(.footnote)
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color.black)
                .navigationTitle("Settings")
            }
            .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            reload()
            WidgetCenter.shared.getCurrentConfigurations { result in
                let count = try? result.get().filter { $0.kind == "DrecoPhoto" }.count
                DispatchQueue.main.async { homeWidgetCount = count }
            }
        }
        .fileExporter(isPresented: $exporting, document: WidgetBackup(items: designs), contentType: .json, defaultFilename: "Dreco-widgetlar") { result in
            switch result {
            case .success: backupMessage = "Yedek kaydedildi."
            case .failure(let failure): backupMessage = failure.localizedDescription
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let library = try PhotoLibrary.studio()
                let items = try JSONDecoder().decode([PhotoDesign].self, from: Data(contentsOf: url))
                guard items.allSatisfy({ UIImage(data: $0.photo) != nil }) else { throw CocoaError(.fileReadCorruptFile) }
                var existing = Set(try library.list().map(\.id))
                var added = 0
                defer {
                    reload()
                    if added > 0 { WidgetCenter.shared.reloadTimelines(ofKind: "DrecoPhoto") }
                }
                for item in items where existing.insert(item.id).inserted {
                    try library.save(item)
                    added += 1
                }
                backupMessage = "\(added) widget eklendi. Zaten kayıtlı olanlar atlandı."
            } catch { backupMessage = error.localizedDescription }
        }
        .sheet(item: $draft, onDismiss: reload) { design in
            PhotoEditor(design: design, saved: designs.contains { $0.id == design.id })
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showingPlayer) {
            ZStack(alignment: .topTrailing) {
                PlayerPage().ignoresSafeArea()
                Button("Kapat", systemImage: "xmark.circle.fill") { showingPlayer = false }
                    .labelStyle(.iconOnly)
                    .font(.title)
                    .padding()
            }
            .background(.black)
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

private struct WidgetBackup: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let items: [PhotoDesign]

    init(items: [PhotoDesign]) { self.items = items }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw CocoaError(.fileReadCorruptFile) }
        items = try JSONDecoder().decode([PhotoDesign].self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: try JSONEncoder().encode(items))
    }
}

private struct PlayerPage: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.isOpaque = false
        view.backgroundColor = .black
        view.load(URLRequest(url: URL(string: "https://rolexinho7.github.io/dreco-player/")!))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}
}