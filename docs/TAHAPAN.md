# Rencana Pengerjaan 5 Tahap

Setiap tahap diakhiri dengan `flutter analyze` bersih dan `flutter test` lulus, lalu di-commit
dan di-push oleh anggota penanggung jawab (PJ) dari akun GitHub-nya sendiri.

| Tahap | Isi | Praktikum | Minggu | Status |
|-------|-----|-----------|--------|--------|
| 1 | Fondasi: struktur folder, model, 5 ChangeNotifier, simulator sensor dan logika otomasi, navigasi BottomNavigationBar + Drawer, 10 halaman, proposal | P6, P7 | 1 | ✅ |
| 2 | Data lokal: SQLite (perangkat, aturan_otomasi, log_kejadian) + CRUD parameterized, shared_preferences (mode gelap, interval simulasi), data tetap ada setelah aplikasi ditutup | P9 | 1 | ✅ |
| 3 | REST API: `CuacaService` GET Open-Meteo + `LaporanService` POST laporan ke JSONPlaceholder, model `fromJson`/`toJson`, FutureBuilder (loading, error, kosong, timeout), cache SQLite suhu luar | P8, P9 | 1 | ✅ |
| 4 | Firebase: Auth + AuthGate, Firestore per pengguna secara realtime (StreamBuilder), sinkronisasi offline-first, Security Rules, FCM notifikasi suhu tinggi | P10 | 2 | ✅ |
| 5 | Kualitas dan rilis: integration test, temuan DevTools, ikon, splash, versi 1.0.0, keystore dan signing, APK/AAB release, README final, tag `v1.0.0`, laporan | P11, P12 | 2 | ✅ kode |

Feature freeze setelah Tahap 4; Tahap 5 hanya perbaikan bug, pengujian, dan rilis.

## Rincian per tahap

### Tahap 1: Fondasi (selesai)
- Model `Perangkat`, `AturanOtomasi`, `LogKejadian` lengkap dengan `toMap`/`fromMap`.
- `OtomasiService`: aturan set point dengan histeresis; `SimulatorSensor`: data sensor simulasi.
- State: `PerangkatState`, `OtomasiState`, `LogState`, `SettingsState`, `MonitorState`.
- Halaman: Dasbor, Perangkat, Detail Perangkat, Form Perangkat, Otomasi, Form Aturan, Log,
  Suhu Luar (kerangka), Pengaturan, dialog Tentang.
- Test: 16 unit test, 4 widget test.

### Tahap 2: Data lokal (selesai)
- `lib/storage/app_database.dart`: skema versi 1 (tabel `perangkat`, `aturan_otomasi`,
  `log_kejadian`), daftar migrasi untuk versi berikutnya, data contoh saat pertama dibuat.
- DAO per tabel (`PerangkatDao`, `AturanDao`, `LogDao`) dengan parameterized query;
  log dibatasi 200 baris terbaru, nilai sensor disimpan dengan batch.
- `lib/storage/preferensi_storage.dart` untuk `mode_gelap` dan `interval_simulasi`.
- State memuat data lewat `muat()` di `main()` dan menyimpan setiap perubahan; widget test
  tetap memakai data di memori.
- Test: 15 test baru (SQLite, preferensi, state yang tersimpan), memakai `sqflite_common_ffi`
  (dikunci 2.3.7+1 di Windows). Total 31 unit test, 4 widget test.

### Tahap 3: REST API (selesai)
- `lib/models/cuaca_luar.dart` (`fromJson`, `toJson`) dan `lib/services/cuaca_service.dart`
  (GET Open-Meteo, batas waktu 10 detik, `ApiException` untuk timeout/offline/server/format).
- `lib/services/laporan_service.dart`: POST `LogKejadian.toJson()` ke JSONPlaceholder,
  menunggu `201 Created` beserta `id`.
- Halaman Suhu Luar: FutureBuilder dengan loading, error + tombol coba lagi, kosong, timeout,
  tarik untuk memuat ulang, dan perbandingan suhu ruangan dengan suhu luar.
- Tombol "Kirim laporan" (POST) pada log suhu tinggi; log yang terkirim ditandai.
- Skema versi 2: tabel `cache_cuaca` (respons terakhir, tampil saat offline) dan kolom
  `log_kejadian.terkirim`.
- Test: 23 test baru (REST API dengan server palsu `MockClient`, cache, migrasi versi 1 ke 2,
  halaman Suhu Luar, kirim laporan). Total 46 unit test, 12 widget test.

### Tahap 4: Firebase (selesai)
- Project Firebase `smartroom-f75e4` dibuat PJ dan dihubungkan dengan `flutterfire configure`
  (langkah di [FIREBASE.md](FIREBASE.md)).
- `lib/services/auth_service.dart` (kontrak + Firebase Authentication, pesan error bahasa
  Indonesia), `lib/state/auth_state.dart`, `lib/auth_gate.dart` (StreamBuilder status
  login), halaman Login dan Daftar dengan validasi form.
- `lib/services/sinkron_service.dart`: Firestore `users/{uid}/perangkat|aturan|log`,
  kirim baris `sinkron = 0` setiap menit dan manual, listener `snapshots()` realtime,
  pemisahan data per akun saat masuk/keluar. `lib/storage/sinkron_dao.dart` dan skema
  versi 3 (tabel `hapus_tertunda`).
- Halaman Data Cloud: `StreamBuilder` pada koleksi log, status sinkron, tanda "dari cache".
- `firestore.rules`: akses hanya untuk pemilik `uid`, validasi kunci dan tipe dokumen.
- `lib/services/notifikasi_service.dart`: izin notifikasi, token FCM disimpan ke
  `users/{uid}`, handler foreground (SnackBar), background, dan terminated (buka Log).
- Test: 21 test baru (akun palsu, Firestore palsu `fake_cloud_firestore`, login, daftar,
  keluar, Data Cloud realtime). Total 60 unit test, 19 widget test.

### Tahap 5: Kualitas dan rilis
Sudah ada di kode:
- Ikon dan splash orisinal (`assets/icon/`), `flutter_launcher_icons`, `flutter_native_splash`,
  versi 1.0.0.
- `integration_test/app_test.dart`: login, tambah perangkat, tambah aturan, log suhu tinggi,
  data tersimpan di SQLite, keluar.
- Format temuan DevTools di [DEVTOOLS.md](DEVTOOLS.md).
- Signing release dari `android/key.properties` (tidak di-commit), R8, panduan
  [RILIS.md](RILIS.md), README final, [CHANGELOG.md](../CHANGELOG.md).

Dikerjakan langsung oleh anggota (tidak bisa dibuat otomatis):
- [ ] Menjalankan integration test di HP/emulator dan mengisi temuan DevTools.
- [ ] Membuat keystore, build APK dan AAB release, memeriksa tanda tangan.
- [ ] Tag `v1.0.0` dan GitHub Release.
- [ ] Laporan PDF (termasuk pernyataan penggunaan AI), video demo, dan slide.

## Pesan commit yang disarankan

Satu tahap dipecah menjadi beberapa commit kecil yang bermakna, misalnya:

| Tahap | Contoh pesan commit |
|-------|---------------------|
| 1 | `feat(model): ...`, `feat(state): ...`, `feat(ui): ...`, `test: ...` |
| 2 | `feat(storage): database SQLite ...`, `feat(state): ... tersimpan ke SQLite` |
| 3 | `feat(api): suhu luar dari Open-Meteo`, `feat(api): kirim laporan kejadian` |
| 4 | `feat(auth): login dan AuthGate`, `feat(firestore): ...`, `feat(fcm): ...` |
| 5 | `test: integration test`, `build: ikon, splash, signing, dan rilis v1.0.0` |

## Alur kerja Git kelompok

1. Selalu ambil perubahan terbaru sebelum bekerja: `git pull`
2. Setelah selesai: `flutter analyze` dan `flutter test` harus lulus.
3. Commit per bagian dengan pesan deskriptif, lalu `git push`.
4. Kredensial (`android/key.properties`, `*.jks`, `*.keystore`) tidak boleh di-commit;
   semuanya sudah ada di `.gitignore`.
