# Firebase SmartRoom

Catatan cara menyiapkan Firebase, menguji Security Rules, dan mencoba notifikasi FCM.

Project Firebase kelompok kami namanya `smartroom-f75e4`, lokasi Firestore
`asia-southeast2`, dan app Android-nya `id.ac.ith.smart_room`. File konfigurasinya sudah ada
di repository. Jadi anggota lain cukup `flutter pub get` lalu `flutter run`, tidak perlu
`flutterfire configure` lagi. Langkah 1 dan 2 hanya dipakai kalau project-nya harus dibuat
ulang.

## 1. Buat project

1. Buka <https://console.firebase.google.com>, pilih Add project, lalu isi namanya
   (misalnya `smartroom-kelompok18`). Google Analytics boleh dimatikan.
2. Masuk ke Build > Authentication > Get started > Sign-in method, aktifkan
   Email/Password.
3. Masuk ke Build > Firestore Database > Create database. Pilih lokasi
   `asia-southeast2 (Jakarta)` dan production mode. Di mode ini semua akses ditolak dulu
   sampai Rules di langkah 3 di-publish.

## 2. Hubungkan ke aplikasi

Jalankan di folder project:

```
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```

Kalau di Windows perintah `flutterfire` tidak dikenali, tambahkan
`%LOCALAPPDATA%\Pub\Cache\bin` ke PATH, atau jalankan
`dart pub global run flutterfire_cli:flutterfire configure --platforms=android`.

Perintah itu mengubah beberapa file:

- `lib/firebase_options.dart` ditimpa (sebelumnya masih file sementara)
- `android/app/google-services.json` dan `firebase.json` dibuat
- plugin `com.google.gms.google-services` versi 4.4.4 ditambahkan di
  `android/settings.gradle.kts` dan `android/app/build.gradle.kts`

Kalau muncul error `429 ... Provision requests per minute`, tunggu satu menit lalu coba lagi.

File konfigurasi di atas boleh di-commit (modul 14.2). `apiKey` di dalamnya hanya penanda
project, bukan kata sandi. Yang menjaga datanya adalah Security Rules. GitHub kadang memberi
peringatan "Google API Key" di tab Security, untuk file Firebase itu wajar. Yang tidak boleh
di-commit adalah `key.properties`, file `.jks`, dan kata sandinya.

Setelah selesai jalankan `flutter run`. Layar "Firebase belum siap" harusnya sudah tidak
muncul.

## 3. Publish Security Rules

Dari folder project (`firebase.json` dan `.firebaserc` sudah ada):

```
firebase deploy --only firestore:rules
```

Bisa juga manual: salin isi [firestore.rules](../firestore.rules) ke Firestore Database >
Rules, lalu tekan Publish.

Isi aturannya kurang lebih begini:

- `users/{uid}` dan semua isinya hanya bisa dibaca dan ditulis oleh pemilik `uid` itu
- isi dokumen harus lengkap, tidak boleh ada field tambahan, dan tipenya harus benar
  (misalnya `aktif` bool, `diperbarui` int)
- `jenis` hanya boleh nilai yang ada di aplikasi, set point 16–35 °C, histeresis 0–5 °C
- email di `users/{uid}` harus sama dengan email akun yang login
- path selain itu ditolak semua

## 4. Uji Rules di Rules Playground

Buka Rules Playground di halaman Rules. `UID_A` diisi uid akun dari Authentication > Users,
sedangkan `UID_B` diisi uid sembarang sebagai akun orang lain.

| No | Operasi | Path | Login sebagai | Data | Hasil yang benar |
|----|---------|------|---------------|------|------------------|
| 1 | get | `/users/UID_A/perangkat/p1` | UID_A | - | Allow |
| 2 | get | `/users/UID_A/perangkat/p1` | UID_B | - | Deny |
| 3 | get | `/users/UID_A/perangkat/p1` | tidak login | - | Deny |
| 4 | create | `/users/UID_A/aturan/a9` | UID_A | `{"lokasi":"Lab","setPoint":27,"aktif":true,"histeresis":1}` | Allow |
| 5 | create | `/users/UID_A/aturan/a9` | UID_A | sama, tapi `"setPoint":50` | Deny |
| 6 | create | `/users/UID_A/log/l9` | UID_A | log lengkap ditambah `"admin":true` | Deny |
| 7 | update | `/users/UID_A` | UID_A | `{"email":"orang.lain@contoh.com","diperbarui":1}` | Deny |
| 8 | get | `/pengaturan/global` | UID_A | - | Deny |

Screenshot hasil Allow dan Deny untuk laporan.

## 5. Coba sinkronisasi

1. Daftar akun baru di aplikasi. Data contoh (3 ruangan) otomatis terkirim ke `users/{uid}`
   di Firestore.
2. Di Firebase Console, ubah `setPoint` di `users/{uid}/aturan/a1`. Slider Lab Komputer 1 di
   tab Otomasi harus ikut berubah tanpa dimuat ulang.
3. Hapus satu dokumen di `users/{uid}/log`. Di halaman Data Cloud (menu Drawer) log itu
   langsung hilang.
4. Matikan internet, ubah set point di aplikasi, lalu buka Data Cloud. Akan muncul
   "1 perubahan menunggu dikirim" dan tulisan offline. Nyalakan lagi internetnya dan tekan
   Sinkronkan sekarang, nilai di Console ikut berubah.
5. Keluar, lalu login dengan akun lain. Data akun pertama tidak boleh kelihatan. Setelah
   login lagi dengan akun pertama, datanya kembali dari cloud.

## 6. Coba notifikasi FCM

1. Jalankan aplikasi di HP atau emulator yang ada Google Play, login, lalu izinkan
   notifikasi (Android 13 ke atas).
2. Ambil token FCM dari log `flutter run` (baris `Token FCM: ...`) atau dari field `fcmToken`
   di dokumen `users/{uid}`.
3. Buka Run > Messaging > Create your first campaign > Firebase Notification messages. Isi
   judul `Suhu tinggi` dan teks `Lab Jaringan 29,0 °C melampaui set point 27,0 °C`, lalu
   pilih Send test message dan tempel tokennya.

| Kondisi | Caranya | Yang harus terjadi |
|---------|---------|--------------------|
| Foreground | aplikasi sedang dibuka | muncul SnackBar berisi judul dan teks, tombol Lihat log membuka Log suhu tinggi |
| Background | tekan Home, lalu kirim | muncul notifikasi di status bar, kalau ditekan membuka Log suhu tinggi |
| Terminated | tutup aplikasi dari recent apps, lalu kirim | muncul notifikasi di status bar, kalau ditekan aplikasi terbuka lalu masuk ke Log suhu tinggi |

## 7. Screenshot untuk laporan

- Authentication > Users (akun uji, kata sandinya jangan ikut)
- isi Firestore: `users/{uid}/perangkat`, `aturan`, dan `log`
- Rules yang sudah di-publish dan hasil Rules Playground (Allow dan Deny)
- perubahan dari Console yang langsung muncul di aplikasi
- notifikasi FCM di ketiga kondisi
