# Proposal SmartRoom

**Soal D: SmartRoom (Monitoring dan Otomasi Ruangan)**
Proyek Akhir Pemrograman Mobile, Ilmu Komputer ITH, 2026/2027.

## 1. Latar Belakang

Suhu ruangan laboratorium perlu dijaga supaya komputer dan perangkat jaringan tidak
kepanasan. AC di ruangan biasanya dinyalakan dan dimatikan manual. Akibatnya ruangan bisa
terlalu panas waktu praktikum, atau AC tetap menyala padahal ruangannya sudah dingin.

Karena itu kami membuat SmartRoom. Aplikasi ini memantau suhu setiap ruangan, menyalakan AC
otomatis kalau suhunya melewati set point, dan mencatat setiap kejadian. Sesuai ketentuan
soal, data sensornya memakai simulasi dari aplikasi.

## 2. Tujuan dan Ruang Lingkup

Yang dibuat di aplikasi ini:

- dasbor untuk melihat suhu setiap ruangan dan status perangkat secara realtime
- set point suhu dan tombol otomasi untuk setiap ruangan
- log kejadian kalau suhu melewati set point atau AC menyala/mati
- suhu luar ruangan dari Open-Meteo sebagai pembanding
- data perangkat dan log disimpan di HP (bisa offline) dan di Firestore per pengguna
- notifikasi FCM kalau suhu melewati batas

Aplikasi ini tidak terhubung ke sensor atau AC sungguhan. Suhu ruangan dan AC-nya simulasi.

## 3. User Story

| No | Sebagai | Saya ingin | Agar |
|----|---------|-----------|------|
| 1 | petugas lab | melihat suhu setiap ruangan di satu dasbor | kondisi semua ruangan terpantau sekaligus |
| 2 | petugas lab | melihat suhu berubah secara realtime | saya tahu kondisi sekarang tanpa memuat ulang |
| 3 | petugas lab | menambah, mengubah, dan menghapus perangkat | daftar perangkat sesuai kondisi lab |
| 4 | petugas lab | memfilter perangkat per ruangan | perangkat satu ruangan mudah dicari |
| 5 | petugas lab | membuka detail perangkat | saya melihat nilai terakhir, status, dan waktu pembaruan |
| 6 | petugas lab | mengatur set point suhu per ruangan | batas panas sesuai kebutuhan ruangan |
| 7 | petugas lab | menyalakan atau mematikan otomasi | saya bisa memilih mode otomatis atau manual |
| 8 | petugas lab | pendingin menyala otomatis saat suhu melewati set point | ruangan cepat dingin tanpa harus menyalakan AC sendiri |
| 9 | petugas lab | melihat log kejadian suhu tinggi | saya tahu kapan dan di mana suhu bermasalah |
| 10 | petugas lab | membandingkan suhu ruangan dengan suhu luar | saya tahu penyebab ruangan panas |
| 11 | petugas lab | menerima notifikasi saat suhu melewati batas | saya bisa cepat mengecek walaupun aplikasi tertutup |
| 12 | pengguna | login dengan email dan kata sandi | data perangkat saya terpisah dari pengguna lain |
| 13 | pengguna | memakai mode gelap | layar tidak silau di ruangan redup |

## 4. Wireframe

Ini masih rancangan awal, jadi tampilan akhirnya tidak sama persis.

```
(1) Dasbor                     (2) Perangkat                 (3) Detail Perangkat
+--------------------------+   +--------------------------+   +--------------------------+
| = Dasbor            [>]  |   | = Perangkat         [>]  |   | <- Detail    [edit][hps] |
| Perangkat aktif  5/6     |   | [Semua][Lab Jar][Lab K1] |   |          (o)             |
| Otomasi aktif    3       |   | (o) Sensor Lab K1  27,4° |   |   Sensor Suhu Lab K1     |
| Simulasi berjalan 09:12  |   |     Lab K1 · Online      |   |        27,4 °C           |
| [Suhu luar ruangan    >] |   | (*) AC Lab K1   Setel 24 |   | Jenis   Sensor suhu      |
| Ruangan                  |   |     Lab K1 · Mati        |   | Lokasi  Lab Komputer 1   |
| Lab Jaringan     28,6 °C |   | ...                      |   | Status  Online     [on]  |
|  SP 27 [Otomasi][AC on]  |   |                     (+)  |   |                          |
| Kejadian terbaru ...     |   |                          |   |                          |
| [Dsb|Prk|Otomasi|Log]    |   | [Dsb|Prk|Otomasi|Log]    |   |                          |
+--------------------------+   +--------------------------+   +--------------------------+

(4) Otomasi                    (5) Log Kejadian              (6) Suhu Luar (Open-Meteo)
+--------------------------+   +--------------------------+   +--------------------------+
| = Otomasi           [>]  |   | = Log Kejadian      [>]  |   | <- Suhu Luar Ruangan     |
| Lab Jaringan [edit][on]  |   | [Semua][Tinggi]... [hps] |   |   Parepare               |
| Suhu sekarang 28,6 °C    |   | ! Suhu Lab Jar 27,3 °C   |   |     31,2 °C   (luar)     |
| Set point 27,0 °C        |   |    melampaui SP 27,0 °C  |   | Lab Jaringan  28,6 (dlm) |
| |-----o------------|     |   | * Pendingin Lab Jar ...  |   | Selisih       -2,6 °C    |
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

State management memakai Provider. `PerangkatState`, `OtomasiState`, `LogState`,
`SettingsState`, dan `MonitorState` (ditambah `AuthState` di Tahap 4) dipasang dengan
`MultiProvider` di atas `MaterialApp`.

Cara kerja otomasinya: setiap beberapa detik `MonitorState` membaca suhu dari
`SimulatorSensor` dan menyimpannya ke `PerangkatState`. Setelah itu `OtomasiService`
mengecek suhu setiap ruangan. Kalau perlu, AC dinyalakan atau dimatikan, lalu kejadiannya
dicatat di `LogState`.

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

Kolom `sinkron` dipakai supaya aplikasi tetap bisa jalan waktu offline. Nilai 0 artinya
datanya berubah dan belum dikirim ke Firestore, 2 sedang dikirim, dan 1 sudah sama dengan
yang ada di Firestore.

### 6.3 shared_preferences

| Kunci | Tipe | Kegunaan |
|-------|------|----------|
| `mode_gelap` | bool | tema terang atau gelap |
| `interval_simulasi` | int | jarak pembacaan sensor (3, 5, atau 10 detik) |
| `uid_data_lokal` | String | Tahap 4: akun pemilik data SQLite di HP ini |

Di rancangan awal ada kunci `notifikasi_aktif`, tapi tidak jadi dipakai karena izin notifikasi
sudah diatur oleh Android 13 ke atas (diminta waktu pertama kali masuk).

### 6.4 Firestore (Tahap 4)

```
users/{uid}                    { email, fcmToken, diperbarui }
users/{uid}/perangkat/{id}     { nama, lokasi, jenis, nilaiTerakhir, aktif, diperbarui }
users/{uid}/aturan/{id}        { lokasi, setPoint, aktif, histeresis }
users/{uid}/log/{id}           { waktu, lokasi, jenis, suhu, setPoint, pesan, terkirim }
```

`waktu` dan `diperbarui` disimpan dalam milidetik (int), sedangkan `aktif` dan `terkirim`
dalam bool. Id dokumennya sama dengan id di SQLite.

Di Security Rules ([firestore.rules](../firestore.rules)) pengguna hanya bisa membaca dan
menulis data di `users/{uid}` miliknya sendiri (`request.auth.uid == uid`). Field dan tipe
datanya juga dicek, dan path selain itu ditolak.

## 7. API

| Metode | Endpoint | Kegunaan |
|--------|----------|----------|
| GET | `https://api.open-meteo.com/v1/forecast?latitude=-4.01&longitude=119.62&current=temperature_2m,relative_humidity_2m&hourly=temperature_2m&forecast_days=1&timezone=auto` | suhu luar ruangan (koordinat Parepare, bisa diganti) |
| POST | `https://jsonplaceholder.typicode.com/posts` | kirim laporan kejadian suhu tinggi (API latihan, dipakai karena Open-Meteo hanya punya GET sedangkan soal meminta ada operasi tulis) |
