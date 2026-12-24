# Changelog

## 1.0.0

Rilis akhir Proyek Akhir Pemrograman Mobile – Soal D SmartRoom.

### Tahap 5: Kualitas dan rilis
- Integration test alur utama di HP/emulator.
- Ikon aplikasi, adaptive icon, dan splash screen (termasuk Android 12 dan mode gelap).
- Tema warna merah marun `#6D0808`, marun gelap `#2D0000`, hijau sage `#757D6F`, dan
  krem `#EEEAD7` untuk mode terang dan gelap.
- Signing release dari `android/key.properties`, R8 untuk build release.
- Panduan rilis dan format temuan DevTools.

### Tahap 4: Firebase
- Login dan daftar dengan Firebase Authentication, `AuthGate`.
- Sinkronisasi offline-first SQLite dengan Firestore per pengguna, listener realtime.
- Halaman Data Cloud, Security Rules, notifikasi FCM.
- Skema database versi 3 (`hapus_tertunda`).

### Tahap 3: REST API
- Suhu luar dari Open-Meteo (GET) dengan cache offline.
- Kirim laporan kejadian suhu tinggi (POST).
- Skema database versi 2 (`cache_cuaca`, kolom `terkirim`).

### Tahap 2: Penyimpanan lokal
- Perangkat, aturan otomasi, dan log di SQLite; mode gelap dan interval simulasi di
  shared_preferences.

### Tahap 1: Fondasi
- Dasbor, perangkat, otomasi dengan histeresis, log kejadian, simulasi sensor, mode gelap.
