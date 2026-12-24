# Firebase SmartRoom (Tahap 4)

Panduan menyiapkan project Firebase, menguji Security Rules, dan menguji notifikasi FCM.

Project kelompok: **`smartroom-f75e4`** (Firestore `asia-southeast2`, app Android
`id.ac.ith.smart_room`). Konfigurasinya sudah ada di repository, jadi anggota lain cukup
`flutter pub get` lalu `flutter run`; tidak perlu menjalankan `flutterfire configure` lagi.
Langkah 1–2 di bawah ini dicatat sebagai riwayat dan untuk membuat ulang bila perlu.

## 1. Membuat project

1. Buka <https://console.firebase.google.com>, pilih **Add project**, beri nama
   (misalnya `smartroom-kelompok18`). Google Analytics boleh dimatikan.
2. **Build > Authentication > Get started > Sign-in method**: aktifkan **Email/Password**.
3. **Build > Firestore Database > Create database**: pilih lokasi
   `asia-southeast2 (Jakarta)` dan **production mode** (semua akses ditolak sampai Rules
   pada langkah 3 dipublikasikan).

## 2. Menghubungkan aplikasi (FlutterFire)

Jalankan di folder proyek:

```
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```

Bila perintah `flutterfire` tidak dikenali di Windows, tambahkan
`%LOCALAPPDATA%\Pub\Cache\bin` ke PATH atau jalankan
`dart pub global run flutterfire_cli:flutterfire configure --platforms=android`.

FlutterFire akan:

- menimpa `lib/firebase_options.dart` (sebelumnya berkas sementara);
- membuat `android/app/google-services.json` dan `firebase.json`;
- menambahkan plugin `com.google.gms.google-services` versi 4.4.4 di
  `android/settings.gradle.kts` dan `android/app/build.gradle.kts`.

Bila muncul error `429 ... Provision requests per minute`, tunggu satu menit lalu ulangi.

Berkas konfigurasi tersebut **boleh di-commit** (modul 14.2). `apiKey` di dalamnya hanya
menunjuk project, bukan kata sandi; keamanan data dijaga oleh Security Rules. GitHub bisa
menandainya sebagai "Google API Key" di tab Security; itu wajar untuk berkas Firebase.
Yang tidak boleh masuk repository: `key.properties`, berkas keystore `.jks`, dan kata
sandinya.

Setelah itu jalankan `flutter run`. Layar "Firebase belum siap" tidak muncul lagi.

## 3. Mempublikasikan Security Rules

Dari folder proyek (memakai `firebase.json` dan `.firebaserc` yang sudah ada):

```
firebase deploy --only firestore:rules
```

Atau salin isi [firestore.rules](../firestore.rules) ke **Firestore Database > Rules**,
lalu **Publish**. Ringkasan aturannya:

- hanya pengguna yang masuk dengan `uid` yang sama yang boleh membaca dan menulis
  `users/{uid}` beserta sub-koleksinya;
- setiap dokumen harus punya kunci yang lengkap dan tidak boleh ada kunci tambahan,
  dengan tipe yang benar (misalnya `aktif` bool, `diperbarui` int);
- `jenis` hanya nilai yang dikenal aplikasi, set point 16–35 °C, histeresis 0–5 °C;
- email di `users/{uid}` harus sama dengan email akun yang masuk;
- path lain selalu ditolak.

## 4. Menguji Rules di Rules Playground

Di halaman Rules, buka **Rules Playground**. Isi `uid` dengan uid akun dari
**Authentication > Users** (disebut `UID_A`), dan uid sembarang untuk akun lain (`UID_B`).

| No | Operasi | Path | Login sebagai | Data | Hasil yang benar |
|----|---------|------|---------------|------|------------------|
| 1 | get | `/users/UID_A/perangkat/p1` | UID_A | - | Allow |
| 2 | get | `/users/UID_A/perangkat/p1` | UID_B | - | Deny |
| 3 | get | `/users/UID_A/perangkat/p1` | tidak login | - | Deny |
| 4 | create | `/users/UID_A/aturan/a9` | UID_A | `{"lokasi":"Lab","setPoint":27,"aktif":true,"histeresis":1}` | Allow |
| 5 | create | `/users/UID_A/aturan/a9` | UID_A | sama, tetapi `"setPoint":50` | Deny |
| 6 | create | `/users/UID_A/log/l9` | UID_A | dokumen log lengkap ditambah `"admin":true` | Deny |
| 7 | update | `/users/UID_A` | UID_A | `{"email":"orang.lain@contoh.com","diperbarui":1}` | Deny |
| 8 | get | `/pengaturan/global` | UID_A | - | Deny |

Simpan tangkapan layar hasil Allow dan Deny untuk laporan.

## 5. Menguji sinkronisasi dan realtime

1. Daftar akun baru di aplikasi. Data contoh (3 ruangan) langsung terkirim ke
   `users/{uid}` di Firestore.
2. Di Firebase Console, ubah `setPoint` pada `users/{uid}/aturan/a1`. Slider set point
   Lab Komputer 1 di tab Otomasi ikut berubah tanpa memuat ulang.
3. Hapus satu dokumen di `users/{uid}/log`. Halaman **Data Cloud** (menu Drawer)
   langsung menghapusnya dari daftar.
4. Matikan internet, ubah set point di aplikasi, lalu buka Data Cloud: tampil
   "1 perubahan menunggu dikirim" dan banner offline. Nyalakan internet, tekan
   **Sinkronkan sekarang**: nilai di Console ikut berubah.
5. Keluar, lalu masuk dengan akun lain: data akun pertama tidak terlihat. Masuk lagi
   dengan akun pertama: datanya kembali dari cloud.

## 6. Menguji notifikasi FCM

1. Jalankan aplikasi di HP atau emulator dengan Google Play, masuk, lalu izinkan
   notifikasi (Android 13+).
2. Ambil token FCM dari log `flutter run` (baris `Token FCM: ...`) atau dari field
   `fcmToken` di dokumen `users/{uid}`.
3. Buka **Run > Messaging > Create your first campaign > Firebase Notification messages**.
   Isi judul `Suhu tinggi` dan teks `Lab Jaringan 29,0 °C melampaui set point 27,0 °C`,
   lalu **Send test message** dan tempel token.

| Kondisi | Cara | Yang terjadi |
|---------|------|--------------|
| Foreground | aplikasi sedang dibuka | SnackBar berisi judul dan teks, tombol **Lihat log** membuka Log suhu tinggi |
| Background | tekan tombol Home, lalu kirim | notifikasi di status bar; diketuk membuka Log suhu tinggi |
| Terminated | tutup aplikasi dari daftar aplikasi terbaru, lalu kirim | notifikasi di status bar; diketuk membuka aplikasi lalu Log suhu tinggi |

## 7. Tangkapan layar untuk laporan

- Authentication > Users (akun uji, tanpa kata sandi).
- Firestore: struktur `users/{uid}/perangkat`, `aturan`, `log`.
- Rules yang sudah dipublikasikan dan hasil Rules Playground (Allow dan Deny).
- Perubahan realtime dari Console yang tampil di aplikasi.
- Notifikasi FCM pada ketiga kondisi.
