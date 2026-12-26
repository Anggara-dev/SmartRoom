# Pembagian 5 Tahap Pengerjaan

Pengerjaan SmartRoom kami bagi jadi 5 tahap. Satu tahap dianggap selesai kalau
`flutter analyze` bersih dan `flutter test` lulus. Setelah itu di-commit dan di-push oleh
penanggung jawabnya dari akun GitHub masing-masing.

| Tahap | Isi | Praktikum | Minggu | Status |
|-------|-----|-----------|--------|--------|
| 1 | Dasar aplikasi: folder, model, 5 ChangeNotifier, simulasi sensor, logika otomasi, navigasi, 10 halaman, proposal | P6, P7 | 1 | selesai |
| 2 | Data lokal: SQLite dan CRUD, shared_preferences, data tetap ada setelah aplikasi ditutup | P9 | 1 | selesai |
| 3 | REST API: GET suhu luar dari Open-Meteo, POST laporan ke JSONPlaceholder, FutureBuilder, cache suhu luar | P8, P9 | 1 | selesai |
| 4 | Firebase: login, Firestore realtime per pengguna, sinkronisasi, Security Rules, notifikasi FCM | P10 | 2 | selesai |
| 5 | Rilis: integration test, DevTools, ikon, splash, signing, APK/AAB, README, tag `v1.0.0`, laporan | P11, P12 | 2 | selesai |

Setelah Tahap 4 tidak ada fitur baru lagi. Tahap 5 hanya untuk memperbaiki bug, merapikan
tampilan, pengujian, dan rilis.

## Tahap 1: Dasar aplikasi

- Model `Perangkat`, `AturanOtomasi`, dan `LogKejadian` beserta `toMap`/`fromMap`.
- `OtomasiService` untuk aturan set point dengan histeresis, dan `SimulatorSensor` untuk data
  sensor simulasi.
- State: `PerangkatState`, `OtomasiState`, `LogState`, `SettingsState`, `MonitorState`.
- Halaman Dasbor, Perangkat, Detail Perangkat, Form Perangkat, Otomasi, Form Aturan, Log,
  Suhu Luar (masih kerangka), Pengaturan, dan dialog Tentang.
- Test: 16 unit test dan 4 widget test.

## Tahap 2: Data lokal

- `lib/storage/app_database.dart` berisi tabel `perangkat`, `aturan_otomasi`, dan
  `log_kejadian`, migrasi untuk versi berikutnya, dan data contoh waktu database pertama
  dibuat.
- Setiap tabel punya DAO sendiri (`PerangkatDao`, `AturanDao`, `LogDao`) dan query-nya
  memakai parameter. Log dibatasi 200 baris terbaru.
- `lib/storage/preferensi_storage.dart` menyimpan `mode_gelap` dan `interval_simulasi`.
- State dimuat lewat `muat()` di `main()`, lalu setiap perubahan langsung disimpan. Widget
  test tetap memakai data di memori.
- Test: tambah 15, totalnya 31 unit test dan 4 widget test. Memakai `sqflite_common_ffi` yang
  dikunci di versi 2.3.7+1 untuk Windows.

## Tahap 3: REST API

- `lib/services/cuaca_service.dart` mengambil suhu luar dari Open-Meteo, batas waktunya
  10 detik. Error timeout, offline, server, dan format dibedakan lewat `ApiException`.
  Modelnya ada di `lib/models/cuaca_luar.dart`.
- `lib/services/laporan_service.dart` mengirim `LogKejadian.toJson()` ke JSONPlaceholder dan
  menunggu balasan `201 Created` beserta `id`.
- Halaman Suhu Luar memakai FutureBuilder: ada tampilan loading, error dengan tombol coba
  lagi, kosong, timeout, tarik untuk memuat ulang, dan perbandingan dengan suhu ruangan.
- Tombol "Kirim laporan" di log suhu tinggi. Log yang sudah terkirim diberi tanda.
- Database naik ke versi 2: tabel `cache_cuaca` supaya suhu luar terakhir tetap tampil waktu
  offline, dan kolom `log_kejadian.terkirim`.
- Test: tambah 23, totalnya 46 unit test dan 12 widget test. API-nya diuji dengan server
  palsu (`MockClient`).

## Tahap 4: Firebase

- Project Firebase `smartroom-f75e4` dihubungkan dengan `flutterfire configure`. Langkahnya
  ada di [FIREBASE.md](FIREBASE.md).
- Login dan daftar: `lib/services/auth_service.dart`, `lib/state/auth_state.dart`, dan
  `lib/auth_gate.dart` yang mengecek status login dengan StreamBuilder. Pesan errornya
  bahasa Indonesia.
- `lib/services/sinkron_service.dart` mengirim data yang `sinkron = 0` ke
  `users/{uid}/perangkat|aturan|log` setiap menit atau waktu tombolnya ditekan. Perubahan
  dari cloud diterima lewat `snapshots()`. Data setiap akun dipisah.
- Database naik ke versi 3 dengan tabel `hapus_tertunda` (`lib/storage/sinkron_dao.dart`).
- Halaman Data Cloud menampilkan log dari Firestore dengan StreamBuilder, status sinkron, dan
  keterangan kalau datanya dari cache.
- `firestore.rules`: data hanya bisa diakses pemilik `uid`, field dan tipenya dicek.
- `lib/services/notifikasi_service.dart` mengatur izin notifikasi, menyimpan token FCM ke
  `users/{uid}`, dan menangani notifikasi waktu aplikasi dibuka, di background, dan ditutup.
- Test: tambah 21, totalnya 60 unit test dan 19 widget test. Akun dan Firestore-nya palsu
  (`fake_cloud_firestore`).

## Tahap 5: Rilis

Yang sudah ada di kode:

- Ikon dan splash sendiri di `assets/icon/` (memakai `flutter_launcher_icons` dan
  `flutter_native_splash`), versi 1.0.0.
- Tema abu muda, krem, dan hitam, dan tampilan baru di semua halaman.
- `integration_test/app_test.dart`: login, tambah perangkat, tambah aturan, log suhu tinggi,
  data tersimpan di SQLite, lalu keluar.
- Perbaikan error "setState() or markNeedsBuild() called during build" waktu login.
- Signing release dari `android/key.properties` (tidak di-commit) dan R8. Caranya ada di
  [RILIS.md](RILIS.md).
- Test: tambah 3, totalnya 60 unit test dan 22 widget test.
- Riwayat perubahan ada di [CHANGELOG.md](../CHANGELOG.md).

Hasil pengujian dan rilis pada 26 Desember 2026:

- [x] Integration test lulus di emulator Android 17, dan aplikasinya dicoba di HP Infinix
  X6853 (Android 16). Hasil DevTools ada di [DEVTOOLS.md](DEVTOOLS.md).
- [x] APK dan AAB release ditandatangani dengan keystore kelompok, tanda tangannya sudah
  dicek, dan APK-nya dicoba di HP.
- [x] Tag `v1.0.0`.
- [x] Laporan (termasuk pernyataan penggunaan AI), video demo, dan slide.

## Aturan kerja di Git

1. `git pull` dulu sebelum mulai mengerjakan.
2. Sebelum commit, `flutter analyze` dan `flutter test` harus lulus.
3. Commit per bagian, jangan digabung semua jadi satu. Awalan pesannya `feat`, `fix`,
   `test`, `build`, atau `docs`, misalnya `feat(api): suhu luar dari Open-Meteo`.
4. `android/key.properties`, `*.jks`, dan `*.keystore` jangan di-commit. Semuanya sudah ada
   di `.gitignore`.
