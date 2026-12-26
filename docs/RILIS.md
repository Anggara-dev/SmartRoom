# Cara Rilis SmartRoom 1.0.0

Catatan langkah membuat APK dan AAB release SmartRoom yang ditandatangani dengan
keystore kelompok sendiri.

Penting: file `.jks`, `android/key.properties`, dan kata sandinya jangan sampai masuk ke
repository, laporan, chat, atau tempat pengumpulan tugas. Kata sandi diketik sendiri oleh
yang memegang keystore.

## 1. Buat keystore

Cukup sekali dan dibuat satu orang saja. Simpan di luar folder project, lalu buat
cadangannya. Kalau keystore hilang, aplikasi yang sudah terpasang tidak bisa di-update lagi
dengan versi baru.

```
keytool -genkey -v -keystore D:/KEYSTORE/smartroom-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias smartroom
```

Nanti `keytool` menanyakan kata sandi keystore, kata sandi kunci, nama, dan organisasi.
Kalau `keytool` tidak dikenali, pakai yang ada di folder Android Studio, misalnya
`"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`.

## 2. Hubungkan keystore ke project

Salin [android/key.properties.example](../android/key.properties.example) jadi
`android/key.properties`, lalu isi kata sandi dan lokasi keystore. Di Windows tulis path-nya
pakai garis miring `/`. File ini dibaca oleh `android/app/build.gradle.kts` waktu build
release.

Cek dulu filenya memang diabaikan git:

```
git status --ignored android/key.properties
```

## 3. Build

```
flutter clean
flutter pub get
flutter test
flutter build apk --release
flutter build appbundle --release
```

Hasil build ada di:

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

Kalau `android/key.properties` belum ada, build tetap jalan tapi memakai kunci debug dan
muncul peringatan. APK itu hanya untuk coba-coba, jangan dikumpulkan.

## 4. Cek tanda tangan APK

`keytool -printcert -jarfile` tidak bisa dipakai di sini. Hasilnya "Not a signed jar file"
karena APK sekarang memakai tanda tangan v2/v3. Jadi pakai `apksigner` dari Android SDK,
`<versi>` diganti dengan nama folder yang ada di `build-tools`:

```
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\<versi>\apksigner.bat" verify --print-certs build\app\outputs\flutter-apk\app-release.apk
```

Lihat baris `certificate DN`. Isinya harus nama yang diketik di langkah 1. Kalau masih
`CN=Android Debug`, berarti keystore belum terpakai.

## 5. Coba di HP

```
flutter install --release
```

Yang dicek: ikon dan splash, login, data masih ada setelah aplikasi ditutup, sinkron ke
Firestore, notifikasi FCM, dan versi `1.0.0` di halaman Pengaturan.

## 6. Tag dan GitHub Release

Kalau semua sudah masuk ke `main`:

```
git tag -a v1.0.0 -m "SmartRoom 1.0.0"
git push origin v1.0.0
```

Lalu di GitHub buka Releases > Draft a new release, pilih tag `v1.0.0`, dan lampirkan
`app-release.apk`. Keystore dan `key.properties` jangan ikut dilampirkan.

## 7. Cek terakhir sebelum dikumpulkan

Hasil pengecekan pada 26 Desember 2026:

- [x] `flutter analyze` bersih dan `flutter test` lulus semua (60 unit test, 22 widget test)
- [x] Integration test lulus di emulator Android 17
  (`flutter test integration_test/app_test.dart`)
- [x] Hasil DevTools sudah diisi di [DEVTOOLS.md](DEVTOOLS.md)
- [ ] Security Rules sudah di-publish dan diuji (lihat [FIREBASE.md](FIREBASE.md))
- [x] APK dan AAB sudah memakai keystore kelompok
- [x] Tag `v1.0.0` sudah ada di GitHub
- [ ] GitHub Release `v1.0.0` dengan lampiran `app-release.apk` (langkah 6)
- [x] Laporan PDF, video demo, dan slide sudah siap, penggunaan AI ditulis di laporan
