# Hasil Pengamatan Flutter DevTools

Hasil di bawah diambil pada 26 Desember 2026 di HP Infinix X6853 (Android 16). Performance,
Memory, dan Network memakai build profile, sedangkan Inspector memakai build debug.
Tangkapan layarnya ada di laporan subbab 4.5.

## Cara membuka

```
flutter run --profile
```

Untuk Performance dan Memory kami pakai mode profile, karena di mode debug aplikasinya
memang lebih lambat dari aslinya. Setelah jalan, tekan `v` di terminal atau buka link
DevTools yang muncul.

## Yang diamati

| Tab DevTools | Yang dilakukan di aplikasi | Yang dicatat |
|--------------|---------------------------|--------------|
| Inspector | buka Dasbor dan pilih panel ringkasan | susunan widget, ukuran, dan jarak |
| Performance | menggulir Dasbor dan Log, lalu berpindah tab waktu simulasi berjalan | rata-rata FPS, frame yang lebih dari 16,7 ms (jank) |
| Memory | buka tutup Detail Perangkat 10 kali, lalu garbage collection (GC) | ukuran heap sebelum dan sesudah, jumlah object yang tersisa |
| Network | buka Suhu Luar dua kali, lalu kirim laporan | kode balasan dan lama respons GET dan POST |
| Rebuild stats (Performance) | - | belum diukur |

## Hasil

| No | Tab | Temuan | Bukti | Tindak lanjut |
|----|-----|--------|-------|---------------|
| 1 | Inspector | `PanelUtama` punya padding 20 di semua sisi dan `Column` di dalamnya berukuran 288 x 180. Keempat tab ada di satu `IndexedStack`, jadi tetap hidup waktu pindah tab. | Gambar 16 | tidak perlu diperbaiki |
| 2 | Performance | Rata-rata 60 FPS, tapi ada 5 frame lambat. Contohnya frame 1204 butuh 18,9 ms di sisi UI: build 8,9 ms dan layout 8,5 ms. Raster hanya 3,5 ms. | Gambar 17 | belum diperbaiki, widget penyebabnya perlu dicari dengan Trace Widget Builds |
| 3 | Memory | Setelah GC, heap Dart 14,85 MB sebelum dan 14,87 MB sesudah. Object `PerangkatDetailPage` kembali jadi 0, jadi tidak ada tanda memori bocor. `LogKejadian` tetap 200. | Gambar 18 | tidak perlu diperbaiki |
| 4 | Network | GET Open-Meteo pertama sekitar 1 detik, yang kedua 221 ms karena koneksinya sudah terbuka. POST laporan dibalas 201 dalam 738 ms. | Gambar 19 | tidak perlu diperbaiki, masih jauh di bawah batas 10 detik |

Nomor gambar mengikuti laporan proyek.

## Yang sudah dibuat di kode supaya aplikasi ringan

Ini penjelasan dari kodenya, bukan hasil pengukuran.

- Tombol simulasi memakai `Selector<MonitorState, bool>`, jadi hanya dibangun ulang waktu
  simulasi dijalankan atau dihentikan, tidak setiap langkah.
- Log yang disimpan paling banyak 200 baris terbaru, di SQLite dan di listener Firestore.
- Data dikirim ke Firestore sekaligus dengan `WriteBatch` (paling banyak 450 operasi) setiap
  menit, tidak satu-satu setiap ada perubahan.
- `SinkronService` memuat ulang state hanya kalau data dari cloud memang beda.
- Listener Firestore, timer simulasi, dan timer sinkron dihentikan waktu keluar akun atau
  halaman ditutup (`dispose`).
