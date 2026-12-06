# WidgetDreco

iOS 18 ve üzeri için SwiftUI ve WidgetKit ile geliştirilmiş küçük ve orta boy Ana Ekran widget’ı. Saat ve takvimin yanında fotoğraf widget’ları da sunar. Widget Stüdyosu’nda fotoğraf seç, yerleşimi ve yazıyı düzenle ve tasarımı kaydet. Ana Ekrana **Fotoğraf** widget’ını ekle ve **Widget’ı Düzenle → Tasarım** menüsünden kaydını seç.

## Widget etiketini gizleme

Uygulama ve widget uzantısının görünen paket adı için boş görünen U+2800 karakteri kullanılır. Bu yöntem uygulama ikonunun etiketini de etkileyebilir ve Küçük görünümde gerçek bir iPhone’da doğrulanmalıdır. iOS etiketi gösterirse **Düzenle → Özelleştir → Büyük** seçeneği Ana Ekran etiketlerini gizler. [Apple iPhone Kullanma Kılavuzu](https://support.apple.com/guide/iphone/iph385473442/ios)

## GitHub Actions ile IPA

Bu klasörün içeriğini `.github` dahil GitHub deposunun köküne gönder. Her push, **Actions → iOS IPA → Artifacts → WidgetDreco-IPA** altında imzasız IPA üretir. GitHub arşivini açınca `WidgetDreco-unsigned.ipa` çıkar. Bu dosya stok iPhone’a doğrudan kurulabilmesi için iki hedefi de kapsayan uygun imzaya ihtiyaç duyar.

### Kayıtlı iPhone’a kurulabilen IPA

Apple Developer hesabında ana uygulama ve widget uzantısı için iki açık App ID ve bunlara ait iki Ad Hoc profil oluştur. Hedef cihazın UDID’sini iki profile de ekle. Apple Developer’da iki App ID’de de App Groups özelliğini açıp aynı grubu ekle. Varsayılan grup kimliği `group.<IOS_BUNDLE_ID>`. Grubu bağladıktan sonra iki profili oluştur. Fotoğraf widget’ının kayıtlara erişebilmesi için bu App Group yetkisi iki hedefin imzasında da bulunmalı. Yetki olmadan tasarımlar uygulamada yerel olarak kaydedilir. Aynı uygulama kurulumu ortak gruba erişebildiğinde yerel tasarımlar widget kitaplığına taşınır. GitHub deposunda **Settings → Secrets and variables → Actions** altında aşağıdakileri tanımla.

- Depo değişkeni `IOS_BUNDLE_ID` — Apple Developer hesabına kaydettiğin ana kimlik. Uzantının kimliği ana kimlik + `.widgets`.
- İsteğe bağlı depo değişkeni `IOS_APP_GROUP` — mevcut bir ortak grubu kullanmak için tam grup kimliği. Örneğin `group.com.widgetdreco.app`.
- Gizli değişken `IOS_P12_BASE64` — özel anahtarını içeren Apple Distribution .p12 dosyasının Base64 içeriği.
- Gizli değişken `IOS_P12_PASSWORD` — .p12 parolası.
- Gizli değişken `IOS_APP_PROFILE_BASE64` — ana uygulamanın Ad Hoc .mobileprovision dosyasının Base64 içeriği.
- Gizli değişken `IOS_WIDGET_PROFILE_BASE64` — widget uzantısının Ad Hoc .mobileprovision dosyasının Base64 içeriği.

**Actions → iOS IPA → Run workflow** menüsünden imzalama seçeneğini işaretle. Başarılı çalıştırmada `WidgetDreco-adhoc.ipa` oluşur. Gizli dosyaları depoya ekleme.

## Mac’te Xcode ile açma

`brew install xcodegen` ve proje kökünde `xcodegen generate` komutlarını çalıştır. `WidgetDreco.xcodeproj` dosyasını açıp iPhone simülatöründe uygulamayı başlat.
