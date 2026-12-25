# BikePark AI — Mobile (Flutter)

Aplikasi Flutter untuk memprediksi ketersediaan parkir sepeda/motor kampus
berdasarkan **waktu kedatangan** yang dipilih pengguna: memilih kampus dan
jenis kendaraan, melihat rekomendasi zona + zona yang harus dihindari, peta
zona, forecast per zona, dan — untuk collector — mengunggah foto parkir untuk
dihitung YOLO dan direview manusia.

Aplikasi ini **read-only terhadap prediksi** untuk pengguna umum (tanpa login).
Backend yang dibutuhkan adalah repo `dl_ritsumeikan` (Laravel + ML service) —
ikuti panduan menjalankan project di README repo tersebut terlebih dahulu,
lalu sesuaikan alamat API di bawah dengan cara backend dijalankan.

## Prasyarat

- Flutter dengan Dart SDK `^3.13.4` (cek dengan `flutter doctor`)
- Untuk Android: Android SDK/Emulator. Untuk iOS: **Xcode lengkap** (bukan
  hanya CommandLineTools) — tanpa itu `flutter build ios` akan gagal.
- Backend BikePark AI sudah berjalan dan bisa dijangkau dari device/emulator.

## Menjalankan

```bash
flutter pub get
flutter run          # Android emulator: otomatis memakai http://10.0.2.2:8000/api/v1
```

Alamat API ditentukan saat **compile-time** lewat `--dart-define=API_BASE_URL`.
Nilai default hanya benar untuk Android Emulator yang menunjuk backend lokal
di port 8000 (`php artisan serve` di laptop). Sesuaikan dengan skenario Anda:

| Skenario | Perintah |
|---|---|
| Android Emulator + Laravel lokal (`:8000`) | `flutter run` (default `http://10.0.2.2:8000/api/v1`) |
| Android Emulator + backend Docker (`:8080` di host) | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1` |
| iOS Simulator + Laravel lokal | `flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1` |
| HP fisik (Android/iOS, satu Wi-Fi dengan laptop) | `flutter run --dart-define=API_BASE_URL=http://192.168.x.x:8000/api/v1` — dan jalankan Laravel dengan `php artisan serve --host=0.0.0.0 --port=8000` |

> `10.0.2.2` adalah alamat khusus Android Emulator untuk menuju host laptop.
> Di HP fisik, `localhost`/`127.0.0.1` menunjuk HP itu sendiri, bukan laptop.

Alur di aplikasi: pilih **kampus** → **kendaraan** (sepeda/motor, menyesuaikan
kampus) → gedung tujuan opsional → **waktu kedatangan** → rekomendasi zona.
Ikon kamera di Home membuka alur **Collector**: login dengan akun collector
yang dibuat admin di backend, lalu ambil/unggah foto zona parkir. Hasil
upload dihitung YOLO dan disimpan untuk review manusia — tidak langsung
menjadi data prediksi.

## Build

```bash
flutter analyze
flutter test

# Debug APK (Android emulator/device):
flutter build apk --debug

# Release APK/AAB — wajib backend HTTPS, karena cleartext HTTP hanya
# diizinkan pada build debug di aplikasi ini:
flutter build apk --release --dart-define=API_BASE_URL=https://<server-anda>/api/v1
flutter build appbundle --release --dart-define=API_BASE_URL=https://<server-anda>/api/v1
```

Signing rilis Android dibaca dari `android/key.properties` bila ada
(lihat `android/key.properties.example` — file aslinya ter-gitignore, jangan
pernah di-commit). Tanpa file itu, build release lokal jatuh ke debug key
hanya agar `flutter run --release` bisa jalan lokal; **jangan** rilis build
semacam itu ke toko aplikasi.

Build iOS memerlukan Xcode lengkap dan signing team di Xcode:

```bash
flutter build ios --release --dart-define=API_BASE_URL=https://<server-anda>/api/v1
```

## Test

```bash
flutter analyze
flutter test
```

## Struktur singkat

```
lib/
├── main.dart
├── core/        api_client (Dio), router (go_router), theme + label risiko/sumber
├── features/    onboarding, home, zone_map, zone_detail, collector
├── models/      campus, zone, building, recommendation, prediction, observation, …
└── providers/   Riverpod: rekomendasi, prediksi zona, kampus/gedung, observasi
```

Peta memakai ubin OpenStreetMap (`flutter_map`) dengan marker dari koordinat
zona yang tersimpan; zona tanpa koordinat tetap tampil di daftar bawah peta.

## Troubleshooting

| Gejala | Penyebab & perbaikan |
|---|---|
| Layar error "No connection" | Backend belum jalan, port salah, atau alamat API salah. Samakan port host dengan cara backend dijalankan (lokal `:8000`, Docker `:8080`), dan untuk HP fisik pakai IP LAN laptop. |
| Android Emulator tidak bisa terhubung | Default sudah `10.0.2.2`; jangan ganti dengan `127.0.0.1` kecuali backend se-port dengannya di host yang sama. |
| HP fisik/iOS menolak HTTP | Memang disengaja untuk rilis. Untuk pengembangan lokal pakai build debug (cleartext lokal diizinkan) atau API HTTPS. |
| `flutter build ios` gagal "Application not configured for iOS" | Xcode belum terpasang lengkap — pasang dari App Store lalu `sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer`. |
| Upload collector ditolak (403/401) | Akun harus ber-role `admin` atau `data_collector` di backend; minta admin membuat/mengatur akunnya. Token tersimpan di secure storage perangkat. |
| Map kosong/tidak ada marker | Zona kampus tersebut belum memiliki koordinat tersimpan; zona tetap muncul di daftar di bawah peta. |
