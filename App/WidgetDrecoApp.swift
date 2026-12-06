import SwiftUI

@main
struct WidgetDrecoApp: App {
    @State private var theme: DrecoTheme = .night
    @State private var style: DrecoStyle = .clock

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        TimelineView(.everyMinute) { context in
                            DrecoFace(date: context.date, style: style, theme: theme)
                                .padding(22)
                                .frame(height: 168)
                                .background(theme.background, in: RoundedRectangle(cornerRadius: 28))
                        }
                        Picker("İçerik önizlemesi", selection: $style) {
                            Text("Saat").tag(DrecoStyle.clock)
                            Text("Takvim").tag(DrecoStyle.calendar)
                        }
                        .pickerStyle(.segmented)

                        Picker("Tema önizlemesi", selection: $theme) {
                            ForEach(DrecoTheme.allCases, id: \.self) { option in
                                Text(option.name).tag(option)
                            }
                        }
                        .pickerStyle(.segmented)

                        Text("Ana Ekrana ekle")
                            .font(.headline)
                        Text("Ana Ekrana basılı tut, Düzenle menüsünden Widget Ekle’yi seç ve Dreco’yu ara. Eklediğin widget’a basılı tutup Widget’ı Düzenle ile içerik ve temayı seç.")
                        Text("Etiketleri gizle")
                            .font(.headline)
                        Text("Dreco, Ana Ekran etiketi için boş görünen bir karakter kullanır. Etiket görünürse Düzenle → Özelleştir → Büyük ayarı Ana Ekran etiketlerini gizler.")
                    }
                    .padding(24)
                }
                .navigationTitle("Dreco")
            }
        }
    }
}
