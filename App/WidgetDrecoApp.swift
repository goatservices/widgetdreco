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
    @Environment(\.scenePhase) private var scenePhase
    @State private var designs: [PhotoDesign] = []
    @State private var draft: PhotoDesign?
    @State private var error: String?
    @State private var showingHelp = false
    @State private var localOnly = false
    @State private var search = ""
    @State private var homeWidgetCount: Int?

    @AppStorage("galleryNames") private var galleryNames = true
    @AppStorage("defaultSize") private var defaultSize = PhotoSize.small
    @AppStorage("defaultFilter") private var defaultFilter = PhotoFilter.original
    @AppStorage("defaultFill") private var defaultFill = true
    @State private var iconName = UIApplication.shared.alternateIconName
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
                                                        if galleryNames { Text(design.name).font(.caption.weight(.semibold)).lineLimit(2) }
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
                        Text("by player for players").font(.custom("SnellRoundhand", size: 18, relativeTo: .footnote))
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Yeni tasarım", systemImage: "plus") { draft = PhotoDesign(fill: defaultFill, previewSize: defaultSize, filter: defaultFilter) }
                            .tint(.white)
                    }
                }
            }
            .tabItem { Label("Widgets", systemImage: "square.grid.2x2") }
            NavigationStack {
                List {
                    Section {
                        NavigationLink {
                            Form { Toggle("Galeride widget adlarını göster", isOn: $galleryNames) }
                                .navigationTitle("Genel")
                        } label: { Label("Genel", systemImage: "gearshape") }
                        NavigationLink {
                            List {
                                ForEach(["Orijinal", "Gümüş"], id: \.self) { title in
                                    let name: String? = title == "Orijinal" ? nil : "Silver"
                                    Button {
                                        UIApplication.shared.setAlternateIconName(name) { failure in
                                            DispatchQueue.main.async {
                                                iconName = UIApplication.shared.alternateIconName
                                                iconError = failure?.localizedDescription
                                            }
                                        }
                                    } label: {
                                        HStack {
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
                                Button(design.name) { draft = design }
                            }
                            .overlay { if designs.isEmpty { ContentUnavailableView("Henüz widget yok", systemImage: "photo.stack") } }
                            .navigationTitle("Widget yönetimi")
                        } label: { Label("Widget yönetimi", systemImage: "rectangle.3.group") }
                    }
                    Section("Widget’lar") {
                        NavigationLink {
                            Form {
                                Picker("Boyut", selection: $defaultSize) {
                                    ForEach(PhotoSize.allCases, id: \.self) { Text($0.title).tag($0) }
                                }
                                Picker("Filtre", selection: $defaultFilter) {
                                    ForEach(PhotoFilter.allCases, id: \.self) { Text($0.title).tag($0) }
                                }
                                Toggle("Fotoğrafla çerçeveyi doldur", isOn: $defaultFill)
                            }
                            .navigationTitle("Yeni widget ayarları")
                        } label: { Label("Yeni widget ayarları", systemImage: "slider.horizontal.3") }
                        Button { showingHelp = true } label: {
                            Label(homeWidgetSummary, systemImage: "questionmark.circle")
                        }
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
