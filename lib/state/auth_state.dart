import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

/// State proses akun: sedang memproses dan pesan error terakhir.
///
/// Kegunaan: halaman Login dan Daftar cukup memanggil [masuk] atau
/// [daftar], lalu menampilkan indikator loading dan pesan error dari sini.
/// Siapa yang sedang masuk ditentukan oleh AuthGate lewat StreamBuilder.
class AuthState extends ChangeNotifier {
  AuthState(this._auth);

  final AuthService _auth;

  bool _memproses = false;
  String? _galat;

  bool get memproses => _memproses;

  /// Pesan error terakhir; null bila tidak ada.
  String? get galat => _galat;

  Pengguna? get pengguna => _auth.penggunaSekarang;

  /// True bila berhasil masuk.
  Future<bool> masuk(String email, String sandi) =>
      _jalankan(() => _auth.masuk(email.trim(), sandi));

  /// True bila akun berhasil dibuat.
  Future<bool> daftar(String email, String sandi) =>
      _jalankan(() => _auth.daftar(email.trim(), sandi));

  Future<void> keluar() => _auth.keluar();

  void hapusGalat() {
    if (_galat == null) return;
    _galat = null;
    notifyListeners();
  }

  Future<bool> _jalankan(Future<void> Function() aksi) async {
    _memproses = true;
    _galat = null;
    notifyListeners();
    try {
      await aksi();
      return true;
    } on AuthException catch (e) {
      _galat = e.pesan;
      return false;
    } finally {
      _memproses = false;
      notifyListeners();
    }
  }
}
