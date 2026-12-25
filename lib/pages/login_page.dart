import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../widgets/logo_smartroom.dart';
import 'daftar_page.dart';

/// Validasi email sederhana, dipakai halaman Login dan Daftar.
String? validasiEmail(String? nilai) {
  final email = nilai?.trim() ?? '';
  if (email.isEmpty) return 'Email wajib diisi';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return 'Format email tidak valid';
  }
  return null;
}

/// Firebase Authentication mensyaratkan kata sandi minimal 6 karakter.
String? validasiSandi(String? nilai) {
  if (nilai == null || nilai.isEmpty) return 'Kata sandi wajib diisi';
  if (nilai.length < 6) return 'Kata sandi minimal 6 karakter';
  return null;
}

/// Halaman masuk dengan email dan kata sandi (Tahap 4).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _sembunyikan = true;

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    // Berhasil: AuthGate otomatis berpindah ke aplikasi utama.
    await context.read<AuthState>().masuk(_email.text, _sandi.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final tema = Theme.of(context);
    final skema = tema.colorScheme;
    // Panel atas berada di belakang status bar, jadi ikon status bar
    // dibuat kontras dengan warna panel, bukan warna halaman.
    final gayaStatusBar = skema.brightness == Brightness.light
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: gayaStatusBar,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _PanelMerek(),
              SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _formulir(auth, tema),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formulir(AuthState auth, ThemeData tema) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('input_email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
                labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
            validator: validasiEmail,
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('input_sandi'),
            controller: _sandi,
            obscureText: _sembunyikan,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _masuk(),
            decoration: InputDecoration(
              labelText: 'Kata sandi',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _sembunyikan
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                icon: Icon(_sembunyikan
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () =>
                    setState(() => _sembunyikan = !_sembunyikan),
              ),
            ),
            validator: validasiSandi,
          ),
          if (auth.galat != null) ...[
            const SizedBox(height: 12),
            Text(auth.galat!,
                key: const Key('galat_auth'),
                style: TextStyle(color: tema.colorScheme.error)),
          ],
          const SizedBox(height: 22),
          FilledButton(
            key: const Key('tombol_masuk'),
            onPressed: auth.memproses ? null : _masuk,
            child: auth.memproses
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Masuk'),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const Key('ke_daftar'),
            onPressed: auth.memproses
                ? null
                : () {
                    context.read<AuthState>().hapusGalat();
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const DaftarPage()));
                  },
            child: const Text('Belum punya akun? Daftar'),
          ),
        ],
      ),
    );
  }
}

/// Bagian atas halaman Login: logo, nama aplikasi, dan kegunaannya.
class _PanelMerek extends StatelessWidget {
  const _PanelMerek();

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
          24, MediaQuery.paddingOf(context).top + 72, 24, 36),
      decoration: BoxDecoration(
        color: skema.inverseSurface,
        borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: skema.onInverseSurface),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LogoSmartRoom(ukuran: 84),
            SizedBox(height: 20),
            Text('SmartRoom',
                style: TextStyle(
                    fontSize: 36, height: 1.1, fontWeight: FontWeight.w700)),
            SizedBox(height: 6),
            Text('Masuk untuk memantau ruangan laboratorium',
                style: TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
