import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Notifikasi Firebase Cloud Messaging (Tahap 4).
///
/// Kegunaan: petugas lab menerima notifikasi "suhu tinggi" yang dikirim
/// dari Firebase Console (Messaging) ke token HP ini, di tiga kondisi:
/// - foreground: [mulai] menerima pesan lewat `onMessage`, aplikasi
///   menampilkan SnackBar;
/// - background: Android menampilkan notifikasi di status bar; saat
///   diketuk, `onMessageOpenedApp` membuka halaman Log;
/// - terminated: aplikasi dibuka dari notifikasi, `getInitialMessage`
///   mengembalikan pesannya lalu halaman Log dibuka.
class NotifikasiService {
  NotifikasiService([FirebaseMessaging? messaging])
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;
  final List<StreamSubscription<Object?>> _langganan = [];

  /// Meminta izin notifikasi (Android 13+), mengambil token, lalu
  /// memasang handler pesan.
  Future<void> mulai({
    required Future<void> Function(String token) simpanToken,
    required void Function(RemoteMessage pesan) diLatarDepan,
    required void Function(RemoteMessage pesan) dibuka,
  }) async {
    berhenti();
    try {
      final izin = await _messaging.requestPermission();
      debugPrint('Izin notifikasi: ${izin.authorizationStatus}');

      // getToken() dipakai sesuai modul Praktikum 10; masih berfungsi
      // walau ditandai deprecated pada firebase_messaging versi terbaru.
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      debugPrint('Token FCM: $token');
      if (token != null) await simpanToken(token);

      _langganan
        // ignore: deprecated_member_use
        ..add(_messaging.onTokenRefresh.listen(simpanToken))
        ..add(FirebaseMessaging.onMessage.listen(diLatarDepan))
        ..add(FirebaseMessaging.onMessageOpenedApp.listen(dibuka));

      final awal = await _messaging.getInitialMessage();
      if (awal != null) dibuka(awal);
    } catch (e) {
      // Misalnya Google Play Services tidak ada di emulator.
      debugPrint('Setup FCM gagal: $e');
    }
  }

  void berhenti() {
    for (final l in _langganan) {
      l.cancel();
    }
    _langganan.clear();
  }
}
