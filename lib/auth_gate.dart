import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'pages/login_page.dart';
import 'pages/main_shell.dart';
import 'services/auth_service.dart';
import 'services/notifikasi_service.dart';
import 'services/sinkron_service.dart';
import 'utils/navigasi.dart';

/// Gerbang login (Tahap 4).
///
/// Kegunaan: StreamBuilder mendengarkan status login Firebase. Belum
/// masuk: halaman Login. Sudah masuk: aplikasi utama untuk akun tersebut.
/// Karena mendengarkan stream, keluar akun langsung kembali ke Login.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Stream disimpan agar tidak berlangganan ulang setiap build.
  late final Stream<Pengguna?> _stream =
      context.read<AuthService>().perubahanPengguna;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Pengguna?>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
                child: CircularProgressIndicator(key: Key('memuat_sesi'))),
          );
        }
        final pengguna = snapshot.data;
        if (pengguna == null) return const LoginPage();
        // ValueKey: bila akun berganti, sesi lama dibuang dan dibuat baru.
        return SesiPengguna(key: ValueKey(pengguna.uid), pengguna: pengguna);
      },
    );
  }
}

/// Aplikasi utama selama satu akun masuk.
///
/// Kegunaan: memulai sinkronisasi Firestore dan notifikasi FCM untuk akun
/// ini saat dibuat, dan menghentikannya saat akun keluar.
class SesiPengguna extends StatefulWidget {
  const SesiPengguna({super.key, required this.pengguna});

  final Pengguna pengguna;

  @override
  State<SesiPengguna> createState() => _SesiPenggunaState();
}

class _SesiPenggunaState extends State<SesiPengguna> {
  SinkronService? _sinkron;
  NotifikasiService? _notifikasi;

  @override
  void initState() {
    super.initState();
    // read<T?>: null bila layanan tidak dipasang (widget test).
    _sinkron = context.read<SinkronService?>();
    _notifikasi = context.read<NotifikasiService?>();
    // Dimulai setelah frame pertama selesai: SinkronService langsung
    // memanggil notifyListeners(), dan Flutter melarang tampilan ditandai
    // berubah saat halaman masih dibangun (initState).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _mulaiLayanan();
    });
  }

  void _mulaiLayanan() {
    // Sinkron lebih dulu, karena token FCM disimpan ke akun yang aktif.
    _sinkron?.mulai(widget.pengguna);
    _notifikasi?.mulai(
      simpanToken: (token) async => _sinkron?.simpanTokenFcm(token),
      diLatarDepan: _tampilkanPesan,
      dibuka: (_) => bukaLogSuhuTinggi(),
    );
  }

  /// Pesan FCM saat aplikasi sedang dibuka (foreground). Android tidak
  /// menampilkan notifikasi di status bar pada kondisi ini, jadi
  /// aplikasi menampilkannya sendiri sebagai SnackBar.
  void _tampilkanPesan(RemoteMessage pesan) {
    final judul = pesan.notification?.title ?? 'Notifikasi SmartRoom';
    final isi = pesan.notification?.body;
    kunciMessenger.currentState?.showSnackBar(SnackBar(
      content: Text(isi == null ? judul : '$judul\n$isi'),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(label: 'Lihat log', onPressed: bukaLogSuhuTinggi),
    ));
  }

  @override
  void dispose() {
    _sinkron?.berhenti();
    _notifikasi?.berhenti();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const MainShell();
}
