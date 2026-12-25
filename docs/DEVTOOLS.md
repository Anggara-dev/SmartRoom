# Hasil Pengamatan Flutter DevTools

Tabel hasil di bawah diisi dari pengamatan kami sendiri di HP atau emulator. Kalau ada yang
belum sempat diukur, tulis saja "belum diukur".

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
| Inspector | buka Dasbor dengan 3 ruangan, lalu tab Perangkat | susunan widget, ada overflow atau tidak, jarak yang aneh |
| Performance | jalankan simulasi interval 3 detik selama 1 menit sambil scroll Dasbor dan Log | rata-rata waktu build dan raster per frame, frame yang lebih dari 16 ms (jank) |
| Rebuild stats (Performance) | jalankan simulasi | widget apa saja yang dibangun ulang tiap langkah, apakah `Selector` dan `Consumer` membatasi rebuild |
| Memory | buka tutup halaman Suhu Luar dan Data Cloud 10 kali | memori naik terus (tanda bocor) atau turun lagi setelah GC |
| Network | buka Suhu Luar, kirim laporan, tekan Sinkronkan sekarang | lama respons GET Open-Meteo dan POST laporan, jumlah request Firestore |

## Hasil

| No | Tab | Temuan | Bukti (nama screenshot) | Perbaikan | Hasil setelah diperbaiki |
|----|-----|--------|-------------------------|-----------|--------------------------|
| 1 |  |  |  |  |  |
| 2 |  |  |  |  |  |
| 3 |  |  |  |  |  |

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
