import 'package:firebase_auth/firebase_auth.dart';

/// Akun yang sedang masuk.
class Pengguna {
  const Pengguna({required this.uid, this.email});

  /// Id unik dari Firebase Authentication; menjadi nama dokumen
  /// `users/{uid}` di Firestore.
  final String uid;
  final String? email;

  @override
  bool operator ==(Object other) =>
      other is Pengguna && other.uid == uid && other.email == email;

  @override
  int get hashCode => Object.hash(uid, email);
}

/// Kegagalan login atau daftar dengan pesan berbahasa Indonesia.
class AuthException implements Exception {
  const AuthException(this.pesan);

  final String pesan;

  @override
  String toString() => 'AuthException: $pesan';
}

/// Kontrak layanan akun.
///
/// Kegunaan: halaman dan state hanya mengenal kelas ini, bukan
/// FirebaseAuth. Saat pengujian dipakai layanan palsu (AuthServicePalsu)
/// sehingga test tidak membutuhkan internet atau project Firebase.
abstract class AuthService {
  /// Berubah setiap kali pengguna masuk atau keluar; dipakai AuthGate.
  Stream<Pengguna?> get perubahanPengguna;

  Pengguna? get penggunaSekarang;

  /// Melempar [AuthException] bila email atau kata sandi salah.
  Future<void> masuk(String email, String sandi);

  /// Membuat akun baru lalu langsung masuk.
  Future<void> daftar(String email, String sandi);

  Future<void> keluar();
}

/// Layanan akun memakai Firebase Authentication (email dan kata sandi).
class FirebaseAuthService implements AuthService {
  FirebaseAuthService([FirebaseAuth? auth])
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static Pengguna? _dari(User? user) =>
      user == null ? null : Pengguna(uid: user.uid, email: user.email);

  @override
  Stream<Pengguna?> get perubahanPengguna =>
      _auth.authStateChanges().map(_dari);

  @override
  Pengguna? get penggunaSekarang => _dari(_auth.currentUser);

  @override
  Future<void> masuk(String email, String sandi) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: sandi);
    } on FirebaseAuthException catch (e) {
      throw AuthException(pesanGalat(e.code));
    }
  }

  @override
  Future<void> daftar(String email, String sandi) async {
    try {
      await _auth.createUserWithEmailAndPassword(
          email: email, password: sandi);
    } on FirebaseAuthException catch (e) {
      throw AuthException(pesanGalat(e.code));
    }
  }

  @override
  Future<void> keluar() => _auth.signOut();

  /// Mengubah kode error Firebase menjadi pesan yang mudah dipahami.
  static String pesanGalat(String kode) => switch (kode) {
        'invalid-email' => 'Format email tidak valid.',
        'user-disabled' => 'Akun ini dinonaktifkan.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Email atau kata sandi salah.',
        'email-already-in-use' => 'Email sudah terdaftar. Silakan masuk.',
        'weak-password' => 'Kata sandi terlalu lemah (minimal 6 karakter).',
        'network-request-failed' =>
          'Tidak ada koneksi internet. Login membutuhkan internet.',
        'too-many-requests' =>
          'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
        'operation-not-allowed' =>
          'Login email/kata sandi belum diaktifkan di Firebase Console.',
        _ => 'Gagal memproses akun ($kode).',
      };
}
