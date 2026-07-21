# Erisilebilir Okul

Erisilebilir Okul, farkli engel gruplarina yonelik yardimci teknolojileri tek bir mobil uygulamada birlestiren Flutter tabanli bir projedir.

Uygulama 4 ana baslik etrafinda kurgulanmistir:

1. **Gorme Asistani (Sesli Navigasyon)**
2. **Hareket ve Kontrol (Fiziksel Erisim)**
3. **Isaret Dili Cevirmeni**
4. **Alternatif Iletisim**

Bu yapi sayesinde proje yalnizca tek bir ozellige degil, kurum ici erisilebilirlik deneyiminin butunune odaklanir.

## Ana Kapsam ve Yol Haritasi

### 1) Gorme Asistani (Aktif)
Su an uygulamada calisan cekirdek moduller:

- Sesli Navigasyon (konum + sesli hedef + harita yonlendirmesi)
- Engel ve Tehlike Algilama (kamera + nesne etiketleme + sesli geri bildirim)
- Metin Okuyucu OCR (kamera + metin algilama + sesli okuma)
- Akilli Bina Entegrasyonu (BLE tabanli asansor cagirimi)
- Yuz ve Kisi Tanima (kamera tabanli algilama + sesli geri bildirim)

### 2) Hareket ve Kontrol (Planli Genisleme)
- Fiziksel erisim senaryolari (kampus ici yonlendirme, erisilebilir rota mantigi)
- IoT/BLE/NFC benzeri entegrasyonlar ile hareket destekleri

### 3) Isaret Dili Cevirmeni (Planli Genisleme)
- Isaret dili iletisimi icin ceviri ve yardimci moduller
- Metin/ses ve isaret dili arasinda kopru olusturan akislar

### 4) Alternatif Iletisim (Planli Genisleme)
- Alternatif iletisim panelleri
- Hedef kitleye gore kisilestirilebilir iletisim araclari

## Teknik Yapi

- Flutter + Dart
- Ekran tabanli moduler yapi (`lib/screens`)
- Ortak servis katmani (ornek: TTS, izin, kamera bootstrap)
- Cihaz ozellikleri:
  - Kamera
  - Konum/GPS
  - Mikrofon/Speech-to-Text
  - Bluetooth Low Energy (BLE)

## Kurulum

### On Kosullar
- Flutter SDK (Dart ile birlikte)
- Android Studio veya Xcode (hedef platforma gore)
- Gercek cihaz tavsiye edilir (kamera, BLE, GPS testleri icin)

### Adimlar
1. Bagimliliklari yukleyin:
   - `flutter pub get`
2. Uygulamayi calistirin:
   - `flutter run`

## Izinler

Ozelliklere gore uygulama asagidaki izinleri kullanir:
- Kamera
- Konum
- Mikrofon
- Galeri
- Bluetooth

Konfigurasyon dosyalari:
- Android: `android/app/src/main/AndroidManifest.xml`
- iOS: `ios/Runner/Info.plist`

## Test ve Kalite

### Statik analiz
- `flutter analyze`

### Test
- `flutter test`

### Kisa dogrulama checklisti (4 ana baslik odakli)
- Ana ekranda 4 basligin gorunurlugu dogrulansin.
- 1. baslik altindaki alt modullerin acilisi ve temel akislari dogrulansin.
- Henuz planli olan 2-3-4. basliklar icin navigasyon/yer tutucu davranislari kontrollu kalsin.

## Proje Notlari

- Kamera, BLE, GPS ve mikrofon kullanan moduller gercek cihazda daha saglikli test edilir.
- Uretim dagitimi icin Android/iOS release signing ayarlari ayrica tamamlanmalidir.
- Bu README proje kapsamini 4 ana baslik uzerinden takip etmeyi hedefler; gelisimler bu catiya gore guncellenmelidir.
