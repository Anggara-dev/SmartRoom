import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import 'login_page.dart';

/// Halaman membuat akun baru (Tahap 4).
///
/// Setiap akun punya data sendiri di Firestore `users/{uid}`.
class DaftarPage extends StatefulWidget {
  const DaftarPage({super.key});

  @override
  State<DaftarPage> createState() => _DaftarPageState();
}

class _DaftarPageState extends State<DaftarPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  final _ulangi = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _sandi.dispose();
    _ulangi.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context);
    final ok =
        await context.read<AuthState>().daftar(_email.text, _sandi.text);
    // Berhasil: AuthGate di bawah halaman ini sudah berganti ke aplikasi
    // utama, jadi halaman Daftar cukup ditutup.
    if (ok) navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Akun')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('daftar_email'),
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                    labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                validator: validasiEmail,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('daftar_sandi'),
                controller: _sandi,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Kata sandi (minimal 6 karakter)',
                    prefixIcon: Icon(Icons.lock_outline)),
                validator: validasiSandi,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('daftar_ulangi'),
                controller: _ulangi,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'Ulangi kata sandi',
                    prefixIcon: Icon(Icons.lock_reset)),
                validator: (v) =>
                    v != _sandi.text ? 'Kata sandi tidak sama' : null,
              ),
              if (auth.galat != null) ...[
                const SizedBox(height: 12),
                Text(auth.galat!,
                    key: const Key('galat_daftar'),
                    style: TextStyle(color: tema.colorScheme.error)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('tombol_daftar'),
                onPressed: auth.memproses ? null : _daftar,
                child: auth.memproses
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Daftar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
