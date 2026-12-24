# Proposal SmartRoom

**Soal D: SmartRoom (Monitoring dan Otomasi Ruangan)**
Proyek Akhir Pemrograman Mobile, Ilmu Komputer ITH, 2026/2027.

## 1. Latar Belakang

Laboratorium perlu memantau suhu ruangan agar komputer dan perangkat jaringan tidak
kepanasan. Selama ini pendingin (AC) dinyalakan dan dimatikan manual, sehingga ruangan
sering terlalu panas saat praktikum atau AC menyala terus saat ruangan sudah dingin.
SmartRoom memantau suhu setiap ruangan, menyalakan pendingin otomatis saat suhu
melampaui set point, dan mencatat setiap kejadian. Data sensor disimulasikan oleh aplikasi,
sesuai ketentuan soal.

## 2. Tujuan dan Ruang Lingkup

- Dasbor realtime suhu setiap ruangan dan status perangkat.
- Set point suhu dan saklar otomasi per ruangan.
- Log kejadian saat suhu melampaui set point dan saat pendingin berubah status.
- Suhu luar ruangan dari Open-Meteo sebagai pembanding.
- Data perangkat dan log tersimpan lokal (offline) dan di Firestore per pengguna.
- Notifikasi FCM saat suhu melewati batas.

Di luar lingkup: koneksi ke sensor atau AC fisik (diganti simulasi).

## 3. User Story

| No | Sebagai | Saya ingin | Agar |
|----|---------|-----------|------|
| 1 | petugas lab | melihat suhu setiap ruangan di satu dasbor | kondisi semua ruangan terpantau sekaligus |
| 2 | petugas lab | melihat suhu berubah secara realtime | saya tahu kondisi terkini tanpa memuat ulang |
| 3 | petugas lab | menambah, mengubah, dan menghapus perangkat | daftar perangkat sesuai kondisi lab |
| 4 | petugas lab | memfilter perangkat per ruangan | perangkat satu ruangan mudah dicari |
| 5 | petugas lab | membuka detail perangkat | saya melihat nilai terakhir, status, dan waktu pembaruan |
| 6 | petugas lab | mengatur set point suhu per ruangan | batas panas sesuai kebutuhan ruangan |
| 7 | petugas lab | menyalakan atau mematikan otomasi | saya bisa memilih mode otomatis atau manual |
| 8 | petugas lab | pendingin menyala otomatis saat suhu melampaui set point | ruangan cepat dingin tanpa campur tangan |
| 9 | petugas lab | melihat log kejadian suhu tinggi | saya tahu kapan dan di mana suhu bermasalah |
| 10 | petugas lab | membandingkan suhu ruangan dengan suhu luar | saya tahu penyebab ruangan panas |
| 11 | petugas lab | menerima notifikasi saat suhu melewati batas | saya segera bertindak walau aplikasi tertutup |
| 12 | pengguna | login dengan email dan kata sandi | data perangkat saya terpisah dari pengguna lain |
| 13 | pengguna | memakai mode gelap | tampilan nyaman di ruangan redup |

## 4. Wireframe

```
(1) Dasbor                     (2) Perangkat                 (3) Detail Perangkat
+--------------------------+   +--------------------------+   +--------------------------+
| = Dasbor            [>]  |   | = Perangkat         [>]  |   | <- Detail Perangkat  ✎ 🗑 |
| Perangkat aktif  5/6     |   | [Semua][Lab Jar][Lab K1] |   |          (o)             |
| Otomasi aktif    3       |   | (o) Sensor Lab K1  27,4° |   |   Sensor Suhu Lab K1     |
| Simulasi berjalan 09:12  |   |     Lab K1 · Online      |   |        27,4 °C           |
| [Suhu luar ruangan    >] |   | (*) AC Lab K1   Setel 24 |   | Jenis   Sensor suhu      |
| Ruangan                  |   |     Lab K1 · Mati        |   | Lokasi  Lab Komputer 1   |
| Lab Jaringan     28,6 °C |   | ...                      |   | Status  Online     [on]  |
|  SP 27 [Otomasi][AC on]  |   |                     (+)  |   |                          |
| Kejadian terbaru ...     |   |                          |   |                          |
| [Dasbor|Perangkat|Otomasi|Log]                           |   |                          |
+--------------------------+   +--------------------------+   +--------------------------+

(4) Otomasi                    (5) Log Kejadian              (6) Suhu Luar (Open-Meteo)
+--------------------------+   +--------------------------+   +--------------------------+
| = Otomasi           [>]  |   | = Log Kejadian      [>]  |   | <- Suhu Luar Ruangan     |
| Lab Jaringan   ✎   [on]  |   | [Semua][Suhu tinggi]..🗑 |   |   Parepare               |
| Suhu sekarang 28,6 °C    |   | 🔥 Suhu Lab Jar 27,3 °C   |   |     31,2 °C   (luar)     |
| Set point 27,0 °C        |   |    melampaui SP 27,0 °C  |   | Lab Jaringan  28,6 (dlm) |
| |-----o------------|     |   | ❄ Pendingin Lab Jar ...   |   | Selisih       -2,6 °C    |
| Menyala >27, mati 26     |   |                          |   | [Coba lagi] saat error   |
|                     (+)  |   |                          |   |                          |
+--------------------------+   +--------------------------+   +--------------------------+

(7) Login (Tahap 4)            (8) Pengaturan
+--------------------------+   +--------------------------+
|        SmartRoom         |   | <- Pengaturan            |
| Email      [          ]  |   | Mode gelap         [on]  |
| Kata sandi [          ]  |   | Interval [3s][5s][10s]   |
| [ Masuk ]  Daftar akun   |   | Versi aplikasi 0.1.0     |
+--------------------------+   +--------------------------+
```

## 5. Arsitektur

```
pages (UI)  ──context.watch/select/read──►  state (ChangeNotifier)
                                              │
                              MonitorState ───┼── SimulatorSensor (data sensor simulasi)
                                              │   OtomasiService  (aturan set point)
                                              ▼
                                services (API, Firebase, repository)
                                   │                     │
                         storage (SQLite, prefs)    Firestore / Open-Meteo
```

- **Provider**: `PerangkatState`, `OtomasiState`, `LogState`, `SettingsState`, `MonitorState`
  (dan `AuthState` pada Tahap 4) dipasang dengan `MultiProvider` di atas `MaterialApp`.
- **Alur otomasi**: setiap interval `MonitorState` membaca sensor dari `SimulatorSensor`,
  memperbarui `PerangkatState`, menilai ruangan dengan `OtomasiService`, lalu menyalakan
  atau mematikan pendingin dan menulis `LogState`.

## 6. Rancangan Struktur Data

### 6.1 Model

| Model | Atribut |
|-------|---------|
| Perangkat | id, nama, lokasi, jenis (sensorSuhu/pendingin), nilaiTerakhir, aktif, diperbarui |
| AturanOtomasi | id, lokasi, setPoint, aktif, histeresis |
| LogKejadian | id, waktu, lokasi, jenis (suhuTinggi/suhuNormal/pendinginNyala/pendinginMati), suhu, setPoint, pesan, terkirim (Tahap 3) |
| CuacaLuar (Tahap 3) | waktu, suhu, kelembapan, perJam (daftar SuhuPerJam: waktu, suhu) |

### 6.2 SQLite (`smart_room.db`, Tahap 2)

```sql
CREATE TABLE perangkat (
  id TEXT PRIMARY KEY, nama TEXT NOT NULL, lokasi TEXT NOT NULL,
  jenis TEXT NOT NULL, nilai_terakhir REAL NOT NULL,
  aktif INTEGER NOT NULL DEFAULT 1, diperbarui INTEGER NOT NULL,
  sinkron INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE aturan_otomasi (
  id TEXT PRIMARY KEY, lokasi TEXT NOT NULL UNIQUE, set_point REAL NOT NULL,
  aktif INTEGER NOT NULL DEFAULT 1, histeresis REAL NOT NULL DEFAULT 1,
  sinkron INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE log_kejadian (
  id TEXT PRIMARY KEY, waktu INTEGER NOT NULL, lokasi TEXT NOT NULL,
  jenis TEXT NOT NULL, suhu REAL NOT NULL, set_point REAL NOT NULL,
  pesan TEXT NOT NULL, sinkron INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX idx_log_waktu ON log_kejadian (waktu);
-- Tahap 3 (skema versi 2): respons Open-Meteo terakhir (teks JSON) agar
-- suhu luar tetap tampil saat offline, dan status laporan kejadian
CREATE TABLE cache_cuaca (
  id INTEGER PRIMARY KEY CHECK (id = 1), data TEXT NOT NULL,
  diambil INTEGER NOT NULL
);
ALTER TABLE log_kejadian ADD COLUMN terkirim INTEGER NOT NULL DEFAULT 0;
-- Tahap 4 (skema versi 3): dokumen Firestore yang harus dihapus saat online;
-- id '*' berarti seluruh koleksi (tombol "Hapus semua log")
CREATE TABLE hapus_tertunda (
  koleksi TEXT NOT NULL, id TEXT NOT NULL, PRIMARY KEY (koleksi, id)
);
```

Kolom `sinkron`: 0 = berubah dan belum terkirim ke Firestore, 2 = sedang dikirim,
1 = sudah sama dengan dokumen di Firestore (offline-first).

### 6.3 shared_preferences

| Kunci | Tipe | Kegunaan |
|-------|------|----------|
| `mode_gelap` | bool | tema terang atau gelap |
| `interval_simulasi` | int | jarak pembacaan sensor (3, 5, atau 10 detik) |
| `uid_data_lokal` | String | Tahap 4: akun pemilik data SQLite di HP ini |

Izin notifikasi memakai izin bawaan Android 13+ (diminta saat pertama masuk), sehingga
kunci `notifikasi_aktif` pada rancangan awal tidak diperlukan.

### 6.4 Firestore (Tahap 4)

```
users/{uid}                    { email, fcmToken, diperbarui }
users/{uid}/perangkat/{id}     { nama, lokasi, jenis, nilaiTerakhir, aktif, diperbarui }
users/{uid}/aturan/{id}        { lokasi, setPoint, aktif, histeresis }
users/{uid}/log/{id}           { waktu, lokasi, jenis, suhu, setPoint, pesan, terkirim }
```

`waktu` dan `diperbarui` disimpan sebagai milidetik (int), `aktif` dan `terkirim` sebagai
bool. Id dokumen sama dengan id baris SQLite.

Security Rules ([firestore.rules](../firestore.rules)): pengguna hanya boleh membaca dan
menulis dokumen di bawah `users/{uid}` miliknya sendiri (`request.auth.uid == uid`); kunci
dan tipe setiap dokumen divalidasi, dan path lain ditolak.

## 7. API

| Metode | Endpoint | Kegunaan |
|--------|----------|----------|
| GET | `https://api.open-meteo.com/v1/forecast?latitude=-4.01&longitude=119.62&current=temperature_2m,relative_humidity_2m&hourly=temperature_2m&forecast_days=1&timezone=auto` | suhu luar ruangan (koordinat Parepare, dapat diubah) |
| POST | `https://jsonplaceholder.typicode.com/posts` | kirim laporan kejadian suhu tinggi (API simulasi untuk syarat operasi tulis, karena Open-Meteo hanya menyediakan GET) |
