# Rilis SmartRoom 1.0.0 (Tahap 5)

Langkah membuat APK dan AAB release yang ditandatangani kunci kelompok sendiri.

> Keystore `.jks`, `android/key.properties`, dan kata sandinya **tidak boleh** masuk
> repository, laporan, chat, maupun sistem pengumpulan. Kata sandi diketik sendiri oleh
> pemegang keystore.

## 1. Membuat keystore (sekali saja)

Dilakukan oleh satu orang pemegang keystore. Simpan berkasnya di luar folder repository
dan buat cadangannya; tanpa keystore yang sama, versi berikutnya tidak bisa
memperbarui aplikasi yang sudah terpasang.

```
keytool -genkey -v -keystore D:/KEYSTORE/smartroom-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias smartroom
```

`keytool` akan menanyakan kata sandi keystore, kata sandi kunci, nama, dan organisasi.
Bila perintah `keytool` tidak dikenali, pakai yang ada di Android Studio, misalnya
`"C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"`.

## 2. Menghubungkan keystore ke Gradle

Salin [android/key.properties.example](../android/key.properties.example) menjadi
`android/key.properties`, lalu isi kata sandi dan lokasi keystore. Pakai garis miring
`/` pada path Windows. `android/app/build.gradle.kts` membaca berkas ini pada build release.

Pastikan berkas tersebut tidak ikut ter-commit:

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

Hasilnya:

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

Bila `android/key.properties` tidak ada, Gradle menampilkan peringatan dan build release
ditandatangani kunci debug. APK seperti itu hanya untuk dicoba, bukan untuk dikumpulkan.

## 4. Memeriksa tanda tangan

APK modern hanya memakai tanda tangan v2/v3, sehingga `keytool -printcert -jarfile`
menjawab "Not a signed jar file". Pakai `apksigner` dari Android SDK (ganti `<versi>`
dengan folder yang ada di `build-tools`):

```
& "$env:LOCALAPPDATA\Android\Sdk\build-tools\<versi>\apksigner.bat" verify --print-certs build\app\outputs\flutter-apk\app-release.apk
```

Baris `certificate DN` harus berisi nama yang diisi pada langkah 1, bukan
`CN=Android Debug`.

## 5. Uji di HP

```
flutter install --release
```

Periksa: ikon dan splash baru tampil, login, data tetap ada setelah aplikasi ditutup,
sinkron Firestore, notifikasi FCM, dan versi `1.0.0` di halaman Pengaturan.

## 6. Tag dan GitHub Release

Setelah semua perubahan masuk ke `main`:

```
git tag -a v1.0.0 -m "SmartRoom 1.0.0"
git push origin v1.0.0
```

Di GitHub, buka **Releases > Draft a new release**, pilih tag `v1.0.0`, lalu lampirkan
`app-release.apk`. Jangan melampirkan keystore atau `key.properties`.

## 7. Daftar periksa sebelum pengumpulan

- [ ] `flutter analyze` tanpa masalah dan `flutter test` lulus semua
- [ ] Integration test lulus di HP/emulator (`flutter test integration_test/app_test.dart`)
- [ ] Temuan DevTools terisi di [DEVTOOLS.md](DEVTOOLS.md)
- [ ] Security Rules dipublikasikan dan diuji (lihat [FIREBASE.md](FIREBASE.md))
- [ ] APK dan AAB release ditandatangani keystore kelompok
- [ ] Tag `v1.0.0` dan GitHub Release
- [ ] Laporan PDF, video demo, dan slide; penggunaan AI dicantumkan di laporan
