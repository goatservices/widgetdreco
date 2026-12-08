import SwiftUI
import WidgetKit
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
    @State private var showingHelp = false
    @State private var localOnly = false
    @State private var search = ""
    @State private var sizeFilter: PhotoSize?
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
        return designs.filter { design in
            let matchesSize = sizeFilter == nil || (design.previewSize ?? .small) == sizeFilter
            let matchesText = term.isEmpty || design.name.localizedStandardContains(term)
                || design.caption.localizedStandardContains(term)
            return matchesSize && matchesText
        }
    }

    var body: some View {
        TabView {
            libraryTab
                .tabItem { Label("Widget’lar", systemImage: "square.grid.2x2") }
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
                    Section {
                        Link("by player for players", destination: URL(string: "https://nolur.com")!)
                    }
                    if localOnly {
                        Text("Tasarımlar bu cihazda saklanıyor. Ana Ekrana aktarmak için ortak App Group imzası gerekiyor.")
                            .font(.footnote)
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Color.black)
                .navigationTitle("Ayarlar")
            }
            .tabItem { Label("Ayarlar", systemImage: "gearshape") }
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
        .sheet(isPresented: $showingHelp) {
            StudioGuide()
        }
    }

    private var libraryTab: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Button {
                        draft = PhotoDesign()
                    } label: {
                        Label("Yeni widget", systemImage: "plus")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color(red: 0.74, green: 0.72, blue: 0.96))
                    .foregroundStyle(.black)

                    if let error {
                        Label(error, systemImage: "exclamationmark.circle")
                            .font(.footnote)
                    }
                    if designs.isEmpty {
                        ContentUnavailableView("Henüz tasarım yok", systemImage: "photo.stack",
                                               description: Text("Bir fotoğrafla ilk widget’ını oluştur."))
                    } else {
                        libraryControls
                        if matches.isEmpty {
                            ContentUnavailableView("Tasarım bulunamadı", systemImage: "magnifyingglass")
                        } else {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 12)], spacing: 12) {
                                ForEach(matches) { design in
                                    designCard(design)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.black)
            .navigationTitle("Tasarımlarım")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Widget ekleme rehberi", systemImage: "questionmark.circle") { showingHelp = true }
                }
            }
        }
    }

    private var libraryControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Tasarımlarda ara", text: $search)
                    .submitLabel(.search)
                if !search.isEmpty {
                    Button("Aramayı temizle", systemImage: "xmark.circle.fill") { search = "" }
                        .labelStyle(.iconOnly)
                }
            }
            .padding(12)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

            Picker("Widget boyutuna göre filtrele", selection: $sizeFilter) {
                Text("Tümü").tag(nil as PhotoSize?)
                ForEach(PhotoSize.allCases, id: \.self) { size in
                    Text(size.title).tag(Optional(size))
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private func designCard(_ design: PhotoDesign) -> some View {
        let size = design.previewSize ?? .small
        return VStack(alignment: .leading, spacing: 3) {
            Button { draft = design } label: {
                Rectangle()
                    .fill(.clear)
                    .frame(height: 104)
                    .overlay {
                        Color.black
                            .aspectRatio(size.aspectRatio, contentMode: .fit)
                            .overlay { PhotoFace(design) }
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .background(.black.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Düzenle: \(design.name)")

            HStack(spacing: 2) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(design.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(size.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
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
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("\(design.name) seçenekleri")
            }
            .padding(.leading, 3)
        }
        .padding(8)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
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
