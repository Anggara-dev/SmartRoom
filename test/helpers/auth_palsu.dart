import 'dart:async';

import 'package:smart_room/services/auth_service.dart';

/// Layanan akun palsu (fake) untuk test.
///
/// Kegunaan: menggantikan Firebase Authentication sehingga alur login,
/// daftar, dan keluar dapat diuji tanpa internet dan tanpa project
/// Firebase. Pesan error memakai teks yang sama dengan FirebaseAuthService.
class AuthServicePalsu implements AuthService {
  AuthServicePalsu({Map<String, String>? akun, Pengguna? masukSebagai})
      : akun = {...?akun},
        _sekarang = masukSebagai;

  /// Akun terdaftar: email -> kata sandi.
  final Map<String, String> akun;

  Pengguna? _sekarang;
  final _perubahan = StreamController<Pengguna?>.broadcast();

  static Pengguna penggunaUntuk(String email) =>
      Pengguna(uid: 'uid-$email', email: email);

  @override
  Stream<Pengguna?> get perubahanPengguna async* {
    // Seperti authStateChanges(): kirim status sekarang lebih dulu.
    yield _sekarang;
    yield* _perubahan.stream;
  }

  @override
  Pengguna? get penggunaSekarang => _sekarang;

  @override
  Future<void> masuk(String email, String sandi) async {
    if (akun[email] != sandi) {
      throw AuthException(FirebaseAuthService.pesanGalat('invalid-credential'));
    }
    _ganti(penggunaUntuk(email));
  }

  @override
  Future<void> daftar(String email, String sandi) async {
    if (akun.containsKey(email)) {
      throw AuthException(
          FirebaseAuthService.pesanGalat('email-already-in-use'));
    }
    akun[email] = sandi;
    _ganti(penggunaUntuk(email));
  }

  @override
  Future<void> keluar() async => _ganti(null);

  void _ganti(Pengguna? pengguna) {
    _sekarang = pengguna;
    _perubahan.add(pengguna);
  }
}
