# SmartRoom

Aplikasi Android untuk **monitoring suhu dan otomasi pendingin ruangan laboratorium**.
SmartRoom menampilkan suhu setiap ruangan secara realtime, menyalakan pendingin otomatis
saat suhu melampaui set point, dan mencatat setiap kejadian. Data sensor disimulasikan oleh
aplikasi. Proyek Akhir Pemrograman Mobile – Soal D.

## Anggota Kelompok

| Nama | NIM | Pembagian tugas |
|------|-----|-----------------|
| Aidhil Anggara | 241011038 | Tahap 1 (fondasi), Tahap 2 (SQLite dan shared_preferences) |
| A.Rafa Muhammad Islah | 241011016 | Tahap 4 (Firebase) |
| Adnan Zaki | 241011039 | Tahap 3 (REST API) |

Tahap 5 (testing dan rilis) dikerjakan bersama. Rincian ada di [docs/TAHAPAN.md](docs/TAHAPAN.md).

> Susunan anggota dan pembagian tahap di atas masih sementara; sesuaikan dengan
> kesepakatan kelompok sebelum dikumpulkan.

## Fitur

| Fitur | Status |
|-------|--------|
| Dasbor realtime: suhu per ruangan, set point, status AC, kejadian terbaru | ✅ Tahap 1 |
| Perangkat: tambah, edit, hapus, filter per ruangan, detail, nyala/mati | ✅ Tahap 1 |
| Set point suhu (slider) dan saklar otomasi per ruangan | ✅ Tahap 1 |
| Otomasi pendingin dengan histeresis dan log kejadian | ✅ Tahap 1 |
| Simulasi sensor suhu (play/pause, interval 3/5/10 detik) | ✅ Tahap 1 |
| Mode gelap | ✅ Tahap 1 |
| Penyimpanan offline: perangkat, aturan, dan log di SQLite; mode gelap dan interval di shared_preferences | ✅ Tahap 2 |
| Suhu luar dari Open-Meteo (GET) dengan cache offline, kirim laporan suhu tinggi (POST) | ✅ Tahap 3 |
| Login, Firestore realtime per pengguna, Security Rules, notifikasi FCM | ✅ Tahap 4 |
| Integration test, ikon, splash, versi 1.0.0, signing release, APK/AAB | ✅ Tahap 5 |

## Penyimpanan Lokal (Offline-first)

Saat aplikasi dibuka, `main()` membaca data dari SQLite (`smart_room.db`) dan
shared_preferences sebelum tampilan pertama muncul, jadi aplikasi tetap lengkap
walaupun HP tidak terhubung ke internet. Setiap perubahan langsung tampil di layar,
lalu ditulis ke penyimpanan:

| Penyimpanan | Isi |
|-------------|-----|
| SQLite `perangkat` | sensor dan pendingin, nilai terakhir, status |
| SQLite `aturan_otomasi` | set point, histeresis, dan saklar otomasi per ruangan |
| SQLite `log_kejadian` | riwayat kejadian, paling banyak 200 log terbaru |
| shared_preferences `mode_gelap` | tema terang atau gelap |
| shared_preferences `interval_simulasi` | jarak pembacaan sensor (3, 5, atau 10 detik) |
| shared_preferences `uid_data_lokal` | akun pemilik data SQLite di HP ini (Tahap 4) |

Semua query memakai parameter `?` + `whereArgs` (parameterized query). Kolom `sinkron`
menandai baris yang belum dikirim ke Firestore (lihat bagian Firebase).

## Cara Kerja Otomasi

Setiap interval simulasi, aplikasi membaca suhu semua sensor, lalu untuk setiap ruangan:

1. Suhu naik melewati set point: log **Suhu tinggi**.
2. Otomasi aktif dan suhu di atas set point: pendingin **dinyalakan**.
3. Suhu turun sampai set point − 1 °C (histeresis): pendingin **dimatikan**.

Histeresis mencegah pendingin menyala-mati terus saat suhu naik turun di sekitar set point.

## Menjalankan Aplikasi

Prasyarat: Flutter stable 3.47 atau lebih baru (Dart ≥ 3.13) dan perangkat/emulator Android
dengan Google Play Services (untuk FCM).

```
flutter pub get
flutter run
```

Aplikasi terhubung ke project Firebase kelompok `smartroom-f75e4` lewat
`lib/firebase_options.dart` dan `android/app/google-services.json`. Bila inisialisasi
Firebase gagal, aplikasi menampilkan layar "Firebase belum siap" beserta petunjuknya.

## Menjalankan Test

```
flutter analyze
flutter test
```

`flutter test` menjalankan unit test dan widget test di laptop, tanpa internet dan tanpa
project Firebase (memakai server API palsu, layanan akun palsu, dan Firestore palsu).

Integration test alur utama (login, tambah perangkat, tambah aturan, log suhu tinggi,
keluar) dijalankan di HP atau emulator Android yang tersambung:

```
flutter test integration_test/app_test.dart
```

Temuan Flutter DevTools dicatat di [docs/DEVTOOLS.md](docs/DEVTOOLS.md).

## Struktur Folder

```
lib/
  main.dart          inisialisasi Firebase, MultiProvider di atas MaterialApp
  auth_gate.dart     StreamBuilder status login: Login atau aplikasi utama
  firebase_options.dart  hasil `flutterfire configure`
  data/              data contoh (3 ruangan, 6 perangkat)
  models/            Perangkat, AturanOtomasi, LogKejadian, CuacaLuar
  state/             ChangeNotifier: Perangkat, Otomasi, Log, Settings, Monitor, Auth
  services/          OtomasiService, SimulatorSensor; CuacaService dan LaporanService
                     (REST API, Tahap 3); AuthService, SinkronService, NotifikasiService
                     (Firebase, Tahap 4)
  storage/           AppDatabase + DAO SQLite (cache suhu luar, status sinkron), PreferensiStorage
  pages/             halaman UI
  widgets/           widget yang dipakai ulang
  utils/             tema, format suhu dan waktu, pembuat id, versi, kunci navigasi
test/
  helpers/           sumber suhu palsu, database dan preferensi uji, server API palsu,
                     layanan akun palsu
  unit/              test model, otomasi, state, SQLite, preferensi, REST API, cache,
                     akun, dan sinkronisasi Firestore
  widget/            test navigasi, layar kecil, Suhu Luar, kirim laporan, login, Data Cloud
integration_test/    alur utama end-to-end di HP/emulator
docs/
  PROPOSAL.md        user story, wireframe, arsitektur, struktur data
  TAHAPAN.md         rencana 5 tahap dan alur kerja Git
  FIREBASE.md        langkah menyiapkan Firebase, uji Security Rules dan FCM
  DEVTOOLS.md        format pencatatan temuan Flutter DevTools
  RILIS.md           keystore, signing, build APK/AAB, tag v1.0.0
assets/icon/         gambar sumber ikon dan splash
firestore.rules      Security Rules Firestore
```

## REST API (Tahap 3)

| Metode | Endpoint | Dipakai untuk |
|--------|----------|---------------|
| GET | `https://api.open-meteo.com/v1/forecast?latitude=-4.01&longitude=119.62&current=temperature_2m,relative_humidity_2m&hourly=temperature_2m&forecast_days=1&timezone=auto` | suhu dan kelembapan luar Parepare sekarang, serta suhu per jam hari ini |
| POST | `https://jsonplaceholder.typicode.com/posts` | laporan kejadian suhu tinggi (API simulasi; server membalas `201` dan `id`) |

Keduanya gratis dan tanpa API key, jadi tidak ada kredensial di repository.

- `CuacaService` ([lib/services/cuaca_service.dart](lib/services/cuaca_service.dart)) dan
  `LaporanService` ([lib/services/laporan_service.dart](lib/services/laporan_service.dart))
  memakai package `http` dengan batas waktu 10 detik. Kegagalan diubah menjadi
  `ApiException` berjenis `timeout`, `offline`, `server` (beserta kode HTTP), atau `format`.
- Model `CuacaLuar` punya `fromJson` (membaca respons Open-Meteo) dan `toJson`;
  `LogKejadian.toJson()` menjadi body POST.
- Offline-first: setiap hasil GET disimpan ke tabel `cache_cuaca`. Saat offline, halaman
  Suhu Luar tetap menampilkan data terakhir dengan banner "Mode offline".
- Halaman **Suhu Luar** memakai `FutureBuilder` dengan kondisi memuat, error/timeout
  (tombol Coba lagi), kosong, dan berisi data, serta tarik untuk memuat ulang. Suhu setiap
  ruangan dibandingkan dengan suhu luar.
- Log **Suhu tinggi** di halaman Log punya tombol **Kirim laporan**. Setelah server
  membalas 201, log ditandai terkirim (kolom `terkirim`) sehingga tidak dikirim dua kali.
- Skema database naik ke versi 2 lewat daftar `AppDatabase.migrasi`; data versi 1 tetap ada.
- Test memakai `MockClient` (server palsu), jadi `flutter test` tidak membutuhkan internet.

## Firebase (Tahap 4)

| Fitur | Cara kerja |
|-------|-----------|
| Login | Firebase Authentication email dan kata sandi. `AuthGate` memakai `StreamBuilder` pada status login: belum masuk ke halaman Login/Daftar, sudah masuk ke aplikasi utama, keluar kembali ke Login. |
| Firestore per pengguna | Data disimpan di `users/{uid}/perangkat`, `users/{uid}/aturan`, dan `users/{uid}/log`. |
| Realtime | `SinkronService` mendengarkan `snapshots()` ketiga koleksi. Perubahan dari HP lain atau dari Firebase Console langsung masuk ke SQLite dan tampilan. Halaman **Data Cloud** memakai `StreamBuilder` langsung pada koleksi log. |
| Offline-first | Aplikasi tetap membaca dan menulis SQLite. Baris `sinkron = 0` dikirim ke Firestore setiap menit dan lewat tombol **Sinkronkan sekarang**. Penghapusan dicatat di tabel `hapus_tertunda` (skema versi 3). Perubahan lokal yang belum terkirim tidak ditimpa data cloud. |
| Akun bergantian | Saat keluar, data dikirim dulu lalu dihapus dari HP. Saat masuk, data akun dimuat dari cloud. Data akun A tidak pernah terkirim ke akun B. |
| Security Rules | [firestore.rules](firestore.rules): hanya pemilik `uid` yang boleh membaca/menulis, kunci dan tipe setiap dokumen divalidasi, set point 16–35 °C, selain itu ditolak. |
| Notifikasi FCM | Token HP disimpan di `users/{uid}.fcmToken`. Foreground: SnackBar dengan tombol "Lihat log". Background dan terminated: notifikasi Android; saat diketuk membuka Log suhu tinggi. |

Konfigurasi hasil FlutterFire (`lib/firebase_options.dart`,
`android/app/google-services.json`) boleh di-commit; keamanan data dijaga oleh Security
Rules, bukan oleh kerahasiaan berkas itu. Langkah lengkap dan skenario uji ada di
[docs/FIREBASE.md](docs/FIREBASE.md).

## Rilis

Versi **1.0.0** (`version: 1.0.0+1` di pubspec.yaml).

- Ikon dan splash dibuat dari `assets/icon/` dengan `flutter_launcher_icons` dan
  `flutter_native_splash` (adaptive icon Android 8+, splash Android 12, mode gelap).
- Palet warna: merah marun `#6D0808`, marun gelap `#2D0000`, hijau sage `#757D6F`, dan
  krem `#EEEAD7`. Semua halaman mengambil warna dari `lib/utils/app_theme.dart`.
- Build release memakai R8 (`isMinifyEnabled`, `isShrinkResources`) dan ditandatangani
  keystore kelompok lewat `android/key.properties`, yang tidak ikut di-commit.
- Langkah membuat keystore, build APK/AAB, memeriksa tanda tangan, dan tag `v1.0.0` ada
  di [docs/RILIS.md](docs/RILIS.md). Riwayat perubahan ada di [CHANGELOG.md](CHANGELOG.md).

## Struktur Data

Rancangan tabel SQLite, kunci shared_preferences, dan koleksi Firestore ada di
[docs/PROPOSAL.md](docs/PROPOSAL.md#6-rancangan-struktur-data).
