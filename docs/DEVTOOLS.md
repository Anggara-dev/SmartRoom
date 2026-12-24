# Temuan Flutter DevTools (Tahap 5)

Isi tabel di bawah dari hasil pengamatan sendiri di HP atau emulator. Jangan menyalin
angka dari sumber lain; tulis "belum diukur" bila memang belum.

## Cara membuka DevTools

```
flutter run --profile
```

Mode profile dipakai untuk Performance dan Memory karena angka mode debug tidak mewakili
aplikasi rilis. Tekan `v` di terminal `flutter run` atau buka tautan DevTools yang
tercetak, lalu pilih tab yang dibutuhkan.

## Skenario yang diamati

| Tab DevTools | Skenario di aplikasi | Yang dicatat |
|--------------|---------------------|--------------|
| Inspector | Dasbor dengan 3 ruangan, tab Perangkat | struktur widget, overflow, padding yang janggal |
| Performance | Simulasi berjalan interval 3 detik selama 1 menit, sambil menggulir Dasbor dan Log | rata-rata waktu build/raster per frame, frame yang melewati 16 ms (jank) |
| Rebuild stats (Performance) | Simulasi berjalan | widget yang dibangun ulang setiap langkah simulasi; apakah `Selector`/`Consumer` membatasi rebuild |
| Memory | Buka-tutup halaman Suhu Luar dan Data Cloud 10 kali | heap naik terus atau kembali turun setelah GC (indikasi kebocoran listener/stream) |
| Network | Buka Suhu Luar, kirim laporan, Sinkronkan sekarang | waktu respons GET Open-Meteo, POST laporan, jumlah request Firestore |

## Hasil

| No | Tab | Temuan | Bukti (nama tangkapan layar) | Tindakan perbaikan | Hasil setelah perbaikan |
|----|-----|--------|------------------------------|--------------------|-------------------------|
| 1 |  |  |  |  |  |
| 2 |  |  |  |  |  |
| 3 |  |  |  |  |  |

## Hal yang sudah dirancang untuk performa

Bagian ini menjelaskan keputusan desain di kode, bukan hasil pengukuran:

- Tombol simulasi memakai `Selector<MonitorState, bool>` sehingga hanya dibangun ulang
  saat status berjalan berubah, bukan setiap langkah simulasi.
- Log dibatasi 200 baris terbaru di SQLite dan di listener Firestore.
- Sinkronisasi Firestore memakai `WriteBatch` (maksimal 450 operasi per batch) setiap
  menit, bukan satu request per perubahan.
- `SinkronService` hanya memuat ulang state bila data dari cloud benar-benar berbeda.
- Listener Firestore, timer simulasi, dan timer sinkron dihentikan saat keluar akun atau
  halaman ditutup (`dispose`).
