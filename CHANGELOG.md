# Changelog

## 1.0.0

Rilis akhir Proyek Akhir Pemrograman Mobile – Soal D SmartRoom.

### Tahap 5: Kualitas dan rilis
- Integration test alur utama di HP/emulator.
- Ikon aplikasi, adaptive icon, dan splash screen (termasuk Android 12 dan mode gelap).
- Tema warna abu muda `#F2F2F2`, krem `#EAE4D5`, kelabu pasir `#B6B09F`, dan hitam
  `#000000` untuk mode terang dan gelap.
- Tampilan baru: panel ringkasan di dasbor, skala suhu dengan penanda set point, angka
  suhu besar, dan halaman Login dengan logo aplikasi.
- Perbaikan: sinkronisasi dimulai setelah halaman pertama tampil, sehingga login tidak
  lagi memunculkan "setState() or markNeedsBuild() called during build" di mode debug.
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
