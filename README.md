# They Chat - BIM493 Assignment 3

Flutter ile gelistirilmis, Supabase uzerinden gercek zamanli mesajlasan
They Chat uygulamasi. Hocanin Week08 ornegindeki TextEditingController,
StatefulWidget, TextField, ElevatedButton ve ListView.builder korunur.

## Gereksinimler

- Flutter 3.41.7 / Dart 3.11.5 veya uyumlu bir Flutter SDK.
- Android SDK ve kabul edilmis Android lisanslari; tarayici denemesi icin Chrome.
- Internet baglantisi. Iki cihaz da ayni Supabase projesini kullanmalidir.

## Calistirma

Proje klasorunde:

```powershell
flutter pub get
flutter devices
flutter run -d chrome --dart-define-from-file=config/supabase.json
```

Android icin once emulatoru baslatin veya USB hata ayiklamasi acik telefonu baglayin.
Gerekirse `flutter doctor --android-licenses` ile lisanslari inceleyin.
Sonra `flutter devices` ciktisindaki kimligi kullanin:

```powershell
flutter run -d DEVICE_ID --dart-define-from-file=config/supabase.json
```

`config/supabase.json` yalnizca proje URL'sini ve public publishable key'i icerir.
Bu anahtar yonetici anahtari degildir. service_role, secret key veya veritabani
sifresi uygulamaya konulmamalidir. Veriye erisimi RLS kurallari belirler.

## Iki kullaniciyla test

1. Uygulamayi iki ayri Android cihaz/emulatorde acin.
2. Birinde `Kagan`, digerinde `Hoca` adiyla Join'e basin.
3. Ilk cihazdan mesaj gonderin; digerinde yenilemeden gorunmelidir.
4. Ikinci cihazdan cevap gonderin; ilk cihazda otomatik gorunmelidir.
5. Uygulamayi yeniden acin; onceki mesajlar veritabanindan yuklenmelidir.
6. Bos veya yalnizca bosluk iceren mesaj gonderilememelidir.

Tarayicida iki bagimsiz kullanici denemesi icin normal ve gizli pencere kullanin.
Ayni tarayici profilindeki sekmeler kaydedilmis anonim oturumu paylasabilir.
Bu uygulamada tek ortak konusma vardir; kullanici arama veya ozel oda bulunmaz.
Gorunen ad kullanici tarafindan secilir, dogrulanmis bir kimlik degildir.

## Arayuz

Kendi mesajlariniz sagda yesil tonlu, diger kullanicilarin mesajlari solda beyaz
baloncuklarda gorunur. Her mesajda gonderen adi ve cihazin yerel saatine cevrilmis
HH:mm bilgisi vardir. Mesaj alani ve Send butonu ekranin altindadir.
Saat emulatorde farkli gorunuyorsa Android cihazinin saat dilimini kontrol edin.

## Kodun akisi

- `lib/main.dart`: Firebase yerine Supabase baslatilir. NamePage bir ad alir,
  kaydedilmis oturum yoksa anonim giris yapar ve CommentPage'i acar.
- `_sendMessage()`: Bos metni engeller, mesaj ve gonderen bilgisini messages
  tablosuna ekler. Basarili olursa kutuyu temizler; hata olursa metni korur.
- `_watchMessages()`: `stream(primaryKey: ['id'])` ile veritabanini dinler.
  Stream State icinde saklandigindan her ekrani yeniden cizmede kurulmaz.
- `StreamBuilder`: Yuklenme, hata, bos liste ve mesaj listesini gosterir.
  `ListView.builder(reverse: true)` yeni mesajlari alta yerlestirir.
- Controller'lar `dispose()` icinde kapatilir. StreamBuilder dinlemeyi yonetir.

## Supabase kurulumu

Teslimle gelen config mevcut odev projesine baglanir; normal calistirmada
yeni Supabase projesi kurmak veya SQL'i yeniden calistirmak gerekmez.
Proje sahibi degerlendirme boyunca projeyi kullanilabilir tutmalidir.

Baska bir Supabase projesine tasimak icin:

1. Yeni bos bir proje olusturun.
2. Authentication > Sign In / Providers altinda Anonymous Sign-Ins'i acin.
3. SQL Editor'de `supabase/schema.sql` dosyasini bir kez calistirin.
4. `config/supabase.json` alanlarini yeni projenin URL'si ve publishable key'i ile degistirin.

SQL dosyasi tabloyu, alan sinirlarini, RLS kurallarini ve Realtime yayinini kurar.
Yalnizca oturumu olan kullanicilar ortak mesajlari okuyabilir; mesaj eklerken
sender_id kendi UID'si olmalidir. Mesaj duzenleme ve silme izni verilmez.
Kimliksiz erisim engellenir. Anonim giris yapan herkes ortak konusmayi gorebilir.

## Kontroller

```powershell
flutter analyze
flutter test
```

Canli Supabase testi iki gecici anonim kullanici ve iki test mesaji olusturur.
Varsayilan test komutunda atlanir; acikca calistirmak icin:

```powershell
flutter test test/live_supabase_test.dart --dart-define-from-file=config/supabase.json --dart-define=RUN_LIVE_TEST=true
```

Canli test iki yonlu Realtime iletisimini, mesajlarin yeniden okunmasini,
kimliksiz okumayi, sahte gondereni, bos mesaji ve duzenleme/silme engelini kontrol eder.
Test mesajlari otomatik silinmez; gerekirse proje sahibi kaldirabilir.

## Teslim

Son teslim PDF'ye gore 10 Aralik 2026, Persembe 23.59.
ZIP adi `firstname_lastname_Assignment3.zip` olmalidir.
Kaynaklar, pubspec.yaml, pubspec.lock, android/, web/, config/, supabase/,
test/, analysis_options.yaml ve bu README dahil edilmelidir.
build/, .dart_tool/, .idea/, .git/ ve makineye ozel android/local.properties
dahil edilmemelidir. flutter pub get gerekli gecici dosyalari yeniden olusturur.
