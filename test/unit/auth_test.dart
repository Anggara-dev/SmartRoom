import 'package:flutter_test/flutter_test.dart';
import 'package:smart_room/pages/login_page.dart';
import 'package:smart_room/services/auth_service.dart';
import 'package:smart_room/state/auth_state.dart';

import '../helpers/auth_palsu.dart';

/// Kegunaan: memastikan AuthState, validasi form, dan pesan error login
/// bekerja tanpa Firebase (memakai layanan akun palsu).
void main() {
  late AuthServicePalsu auth;
  late AuthState state;

  setUp(() {
    auth = AuthServicePalsu(akun: {'petugas@ith.ac.id': 'uji123456'});
    state = AuthState(auth);
  });

  test('masuk dengan akun terdaftar berhasil', () async {
    final ok = await state.masuk(' petugas@ith.ac.id ', 'uji123456');

    expect(ok, isTrue);
    expect(state.galat, isNull);
    expect(state.memproses, isFalse);
    expect(state.pengguna?.email, 'petugas@ith.ac.id');
  });

  test('kata sandi salah menghasilkan pesan berbahasa Indonesia', () async {
    final ok = await state.masuk('petugas@ith.ac.id', 'salah999');

    expect(ok, isFalse);
    expect(state.galat, 'Email atau kata sandi salah.');
    expect(state.pengguna, isNull);
  });

  test('daftar dengan email yang sudah ada ditolak', () async {
    expect(await state.daftar('petugas@ith.ac.id', 'apa saja'), isFalse);
    expect(state.galat, 'Email sudah terdaftar. Silakan masuk.');

    expect(await state.daftar('baru@ith.ac.id', 'uji123456'), isTrue);
    expect(state.pengguna?.uid, 'uid-baru@ith.ac.id');
  });

  test('validasi email dan kata sandi', () {
    expect(validasiEmail(''), 'Email wajib diisi');
    expect(validasiEmail('petugas@ith'), 'Format email tidak valid');
    expect(validasiEmail('petugas@ith.ac.id'), isNull);
    expect(validasiSandi('12345'), 'Kata sandi minimal 6 karakter');
    expect(validasiSandi('123456'), isNull);
  });

  test('kode error Firebase diterjemahkan', () {
    expect(FirebaseAuthService.pesanGalat('network-request-failed'),
        contains('Tidak ada koneksi internet'));
    expect(FirebaseAuthService.pesanGalat('weak-password'),
        contains('minimal 6 karakter'));
    expect(FirebaseAuthService.pesanGalat('kode-baru'), contains('kode-baru'));
  });
}
