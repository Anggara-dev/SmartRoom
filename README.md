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
| Suhu luar dari Open-Meteo dan kirim laporan (POST) | ⏳ Tahap 3 |
| Login, Firestore realtime per pengguna, Security Rules, notifikasi FCM | ⏳ Tahap 4 |
| Integration test, ikon, splash, signing, APK/AAB | ⏳ Tahap 5 |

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

Semua query memakai parameter `?` + `whereArgs` (parameterized query). Kolom `sinkron`
menandai baris yang belum dikirim ke Firestore dan akan dipakai pada Tahap 4.

## Cara Kerja Otomasi

Setiap interval simulasi, aplikasi membaca suhu semua sensor, lalu untuk setiap ruangan:

1. Suhu naik melewati set point: log **Suhu tinggi**.
2. Otomasi aktif dan suhu di atas set point: pendingin **dinyalakan**.
3. Suhu turun sampai set point − 1 °C (histeresis): pendingin **dimatikan**.

Histeresis mencegah pendingin menyala-mati terus saat suhu naik turun di sekitar set point.

## Menjalankan Aplikasi

Prasyarat: Flutter stable 3.47 atau lebih baru (Dart ≥ 3.13) dan perangkat/emulator Android.

```
flutter pub get
flutter run
```

## Menjalankan Test

```
flutter analyze
flutter test
```

## Struktur Folder

```
lib/
  main.dart          MultiProvider di atas MaterialApp
  data/              data contoh (3 ruangan, 6 perangkat)
  models/            Perangkat, AturanOtomasi, LogKejadian
  state/             ChangeNotifier: Perangkat, Otomasi, Log, Settings, Monitor
  services/          OtomasiService, SimulatorSensor (API dan Firebase di Tahap 3–4)
  storage/           AppDatabase + DAO SQLite, PreferensiStorage
  pages/             halaman UI
  widgets/           widget yang dipakai ulang
  utils/             tema, format suhu dan waktu, pembuat id, versi
test/
  helpers/           sumber suhu palsu, database dan preferensi uji
  unit/              test model, otomasi, state, SQLite, dan preferensi
  widget/            test navigasi dan tampilan layar kecil
docs/
  PROPOSAL.md        user story, wireframe, arsitektur, struktur data
  TAHAPAN.md         rencana 5 tahap dan alur kerja Git
```

## Endpoint API

| Metode | Endpoint |
|--------|----------|
| GET | `https://api.open-meteo.com/v1/forecast?latitude=-4.01&longitude=119.62&current=temperature_2m,relative_humidity_2m&timezone=auto` |
| POST | `https://jsonplaceholder.typicode.com/posts` (laporan kejadian, API simulasi) |

## Struktur Data

Rancangan tabel SQLite, kunci shared_preferences, dan koleksi Firestore ada di
[docs/PROPOSAL.md](docs/PROPOSAL.md#6-rancangan-struktur-data).
