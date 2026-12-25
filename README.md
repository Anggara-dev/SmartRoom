# SmartRoom

SmartRoom adalah aplikasi Android untuk memantau suhu ruangan laboratorium dan menyalakan AC
secara otomatis. Kalau suhu ruangan melewati set point, AC dinyalakan dan kejadiannya dicatat
di log. Suhu ruangan dan AC-nya masih simulasi dari aplikasi, belum memakai alat sungguhan.

Aplikasi ini kami buat untuk Proyek Akhir Pemrograman Mobile, Soal D.

## Anggota Kelompok

| Nama | NIM | Tugas |
|------|-----|-------|
| Aidhil Anggara | 241011038 | Tahap 1 (dasar aplikasi), Tahap 2 (SQLite dan shared_preferences) |
| A.Rafa Muhammad Islah | 241011016 | Tahap 4 (Firebase) |
| Muh. Fadil Adnan Zaki | 241011039 | Tahap 3 (REST API) |

Tahap 5 (testing dan rilis) dikerjakan bersama. Rinciannya ada di
[docs/TAHAPAN.md](docs/TAHAPAN.md).

> Pembagian tugas ini masih sementara, dicek lagi bersama kelompok sebelum dikumpulkan.

## Fitur

- Dasbor yang menampilkan suhu setiap ruangan, set point, status AC, dan kejadian terbaru
- Tambah, edit, hapus, dan filter perangkat per ruangan
- Atur set point dan nyalakan atau matikan otomasi untuk setiap ruangan
- Log kejadian waktu suhu tinggi, suhu normal lagi, dan AC menyala atau mati
- Simulasi sensor yang bisa dijalankan dan dihentikan, intervalnya 3, 5, atau 10 detik
- Data tersimpan di HP, jadi tetap bisa dibuka waktu offline
- Suhu luar ruangan dari Open-Meteo dan kirim laporan suhu tinggi
- Login, data di Firestore untuk setiap akun, dan notifikasi FCM
- Mode terang dan mode gelap

## Cara Menjalankan

Yang dibutuhkan: Flutter stable 3.47 ke atas (Dart 3.13.3 ke atas) dan HP atau emulator Android
yang ada Google Play Services, karena dipakai untuk FCM.

```
flutter pub get
flutter run
```

Aplikasi sudah terhubung ke project Firebase kelompok kami, `smartroom-f75e4`, lewat
`lib/firebase_options.dart` dan `android/app/google-services.json`. Kalau Firebase gagal
dijalankan, akan muncul layar "Firebase belum siap" beserta petunjuknya.

## Cara Menjalankan Test

```
flutter analyze
flutter test
```

Unit test dan widget test jalan di laptop tanpa internet. API, akun, dan Firestore-nya memakai
versi palsu khusus untuk test.

Untuk integration test, sambungkan dulu HP atau nyalakan emulator:

```
flutter test integration_test/app_test.dart
```

Yang diuji adalah alur utamanya: login, tambah perangkat, tambah aturan, log suhu tinggi, lalu
keluar. Hasil pengamatan DevTools dicatat di [docs/DEVTOOLS.md](docs/DEVTOOLS.md).

## Cara Kerja Otomasi

Setiap interval, aplikasi membaca suhu semua sensor lalu mengecek ruangannya satu per satu:

1. Kalau suhu naik melewati set point, kejadian "Suhu tinggi" dicatat di log.
2. Kalau otomasinya aktif dan suhu di atas set point, AC dinyalakan.
3. AC baru dimatikan setelah suhu turun 1 °C di bawah set point.

Jarak 1 °C itu namanya histeresis. Tanpa itu, AC bisa menyala dan mati terus waktu suhunya naik
turun di sekitar set point.

## Struktur Folder

```
lib/
  main.dart              mulai Firebase, MultiProvider di atas MaterialApp
  auth_gate.dart         cek status login: ke halaman Login atau aplikasi utama
  firebase_options.dart  hasil flutterfire configure
  data/                  data contoh (3 ruangan, 6 perangkat)
  models/                Perangkat, AturanOtomasi, LogKejadian, CuacaLuar
  state/                 ChangeNotifier: Perangkat, Otomasi, Log, Settings, Monitor, Auth
  services/              otomasi, simulasi sensor, REST API, login, sinkron, notifikasi
  storage/               database SQLite, DAO, shared_preferences
  pages/                 semua halaman
  widgets/               widget yang dipakai di beberapa halaman
  utils/                 tema, format suhu dan waktu, pembuat id, versi, navigasi
test/
  helpers/               data dan layanan palsu untuk test
  unit/                  test model, otomasi, state, SQLite, API, akun, sinkron
  widget/                test navigasi, dasbor, layar kecil, Suhu Luar, login, Data Cloud
integration_test/        test alur utama di HP/emulator
docs/
  PROPOSAL.md            user story, wireframe, arsitektur, struktur data
  TAHAPAN.md             pembagian 5 tahap dan aturan kerja di Git
  FIREBASE.md            cara menyiapkan Firebase, uji Security Rules dan FCM
  DEVTOOLS.md            hasil pengamatan DevTools
  RILIS.md               keystore, build APK/AAB, tag v1.0.0
assets/icon/             gambar ikon dan splash
firestore.rules          Security Rules Firestore
```

## Penyimpanan di HP

Waktu aplikasi dibuka, `main()` membaca data dari SQLite (`smart_room.db`) dan
shared_preferences dulu sebelum halaman pertama muncul. Setiap ada perubahan, tampilannya
langsung berubah lalu datanya disimpan.

| Tempat | Isi |
|--------|-----|
| SQLite `perangkat` | sensor dan AC, nilai terakhir, status |
| SQLite `aturan_otomasi` | set point, histeresis, dan otomasi aktif atau tidak |
| SQLite `log_kejadian` | riwayat kejadian, paling banyak 200 log terbaru |
| shared_preferences `mode_gelap` | tema terang atau gelap |
| shared_preferences `interval_simulasi` | jarak pembacaan sensor (3, 5, atau 10 detik) |
| shared_preferences `uid_data_lokal` | akun pemilik data di HP ini |

Query SQLite memakai `?` dan `whereArgs`, tidak menyambung teks langsung. Rancangan lengkap
tabel dan koleksi Firestore ada di
[docs/PROPOSAL.md](docs/PROPOSAL.md#6-rancangan-struktur-data).

## REST API

| Metode | Endpoint | Dipakai untuk |
|--------|----------|---------------|
| GET | `https://api.open-meteo.com/v1/forecast?latitude=-4.01&longitude=119.62&current=temperature_2m,relative_humidity_2m&hourly=temperature_2m&forecast_days=1&timezone=auto` | suhu dan kelembapan luar di Parepare, dan suhu per jam hari ini |
| POST | `https://jsonplaceholder.typicode.com/posts` | kirim laporan suhu tinggi (API latihan, balasannya `201` dan `id`) |

Dua API ini gratis dan tidak memakai API key.

- Kodenya ada di [lib/services/cuaca_service.dart](lib/services/cuaca_service.dart) dan
  [lib/services/laporan_service.dart](lib/services/laporan_service.dart), memakai package
  `http` dengan batas waktu 10 detik.
- Kalau gagal, error-nya dibedakan lewat `ApiException`: `timeout`, `offline`, `server`, atau
  `format`.
- Halaman Suhu Luar memakai `FutureBuilder`. Ada tampilan waktu memuat, error dengan tombol
  Coba lagi, kosong, dan waktu datanya sudah ada.
- Data suhu luar terakhir disimpan di tabel `cache_cuaca`. Jadi waktu offline halamannya tetap
  berisi, dengan tulisan "Mode offline".
- Log suhu tinggi punya tombol Kirim laporan. Yang sudah terkirim ditandai di kolom `terkirim`
  supaya tidak dikirim dua kali.

## Firebase

- **Login:** memakai Firebase Authentication (email dan kata sandi). `AuthGate` mengecek status
  login dengan `StreamBuilder`.
- **Firestore:** data setiap akun disimpan terpisah di `users/{uid}/perangkat`,
  `users/{uid}/aturan`, dan `users/{uid}/log`.
- **Realtime:** `SinkronService` mendengarkan `snapshots()`, jadi perubahan dari HP lain atau
  dari Firebase Console langsung masuk ke aplikasi. Halaman Data Cloud menampilkan log langsung
  dari Firestore.
- **Offline:** aplikasi selalu membaca dan menulis ke SQLite dulu. Data yang belum terkirim
  ditandai `sinkron = 0`, lalu dikirim setiap menit atau waktu tombol Sinkronkan sekarang
  ditekan. Data yang dihapus waktu offline dicatat di tabel `hapus_tertunda`.
- **Ganti akun:** waktu keluar, data dikirim dulu lalu dihapus dari HP. Waktu masuk lagi,
  datanya dimuat dari cloud.
- **Security Rules:** hanya pemilik `uid` yang bisa membaca dan menulis datanya. Field, tipe
  data, dan batas set point (16–35 °C) juga dicek di [firestore.rules](firestore.rules).
- **Notifikasi FCM:** kalau aplikasi sedang dibuka muncul SnackBar. Kalau di background atau
  ditutup muncul notifikasi Android, dan kalau ditekan membuka Log suhu tinggi.

File konfigurasi Firebase boleh di-commit karena yang menjaga datanya adalah Security Rules.
Cara menyiapkan dan mengujinya ada di [docs/FIREBASE.md](docs/FIREBASE.md).

## Rilis

Versi sekarang 1.0.0 (`version: 1.0.0+1` di pubspec.yaml).

- Ikon dan splash dibuat dari gambar di `assets/icon/` dengan `flutter_launcher_icons` dan
  `flutter_native_splash`.
- Warna aplikasi: abu muda `#F2F2F2`, krem `#EAE4D5`, kelabu pasir `#B6B09F`, dan hitam
  `#000000`. Semuanya diatur di `lib/utils/app_theme.dart`.
- Build release memakai R8 dan ditandatangani dengan keystore kelompok lewat
  `android/key.properties`. File itu tidak ikut di-commit.

Langkah membuat APK dan AAB ada di [docs/RILIS.md](docs/RILIS.md), riwayat perubahannya di
[CHANGELOG.md](CHANGELOG.md).
