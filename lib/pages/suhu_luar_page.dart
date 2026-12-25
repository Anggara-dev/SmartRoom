import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cuaca_luar.dart';
import '../services/api_exception.dart';
import '../services/cuaca_service.dart';
import '../state/perangkat_state.dart';
import '../utils/app_theme.dart';
import '../utils/format.dart';
import '../widgets/judul_bagian.dart';
import '../widgets/keadaan_kosong.dart';
import '../widgets/panel_utama.dart';
import '../widgets/teks_suhu.dart';

/// Suhu luar ruangan dari Open-Meteo sebagai pembanding suhu ruangan.
///
/// Kegunaan: memenuhi syarat Tahap 3 (REST API). FutureBuilder menangani
/// empat kondisi: memuat, error/timeout (dengan tombol Coba lagi), kosong
/// (tidak ada data per jam), dan berisi data. Saat offline, cache SQLite
/// ditampilkan dengan banner "Mode offline".
class SuhuLuarPage extends StatefulWidget {
  const SuhuLuarPage({super.key});

  @override
  State<SuhuLuarPage> createState() => _SuhuLuarPageState();
}

class _SuhuLuarPageState extends State<SuhuLuarPage> {
  CuacaService? _service;

  // Future disimpan di State agar request tidak diulang setiap build.
  Future<HasilCuaca>? _future;

  @override
  void initState() {
    super.initState();
    // read<CuacaService?>: null bila service tidak dipasang (widget test).
    _service = context.read<CuacaService?>();
    _future = _service?.muat();
  }

  Future<void> _muatUlang() async {
    final service = _service;
    if (service == null) return;
    final future = service.muat();
    // Blok { } agar closure setState tidak mengembalikan Future.
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // Error sudah ditampilkan oleh FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suhu Luar Ruangan'),
        actions: [
          IconButton(
            key: const Key('muat_ulang_cuaca'),
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _muatUlang,
          ),
        ],
      ),
      body: _future == null
          ? const KeadaanKosong(
              ikon: Icons.cloud_off,
              judul: 'Layanan cuaca belum tersedia',
              keterangan: 'CuacaService belum dipasang di aplikasi.',
            )
          : FutureBuilder<HasilCuaca>(
              future: _future,
              builder: (context, snapshot) {
                final hasil = snapshot.data;
                final memuat =
                    snapshot.connectionState != ConnectionState.done;

                // 1. Loading pertama kali.
                if (hasil == null && memuat) return const _Memuat();
                // 2. Error atau timeout dan belum ada cache.
                if (hasil == null) {
                  return _TampilanGalat(
                      galat: snapshot.error, onCobaLagi: _muatUlang);
                }
                // 3 dan 4: data dari server atau dari cache.
                return Column(
                  children: [
                    if (memuat) const LinearProgressIndicator(),
                    if (hasil.dariCache)
                      _BannerOffline(
                          diambil: hasil.diambil, onCobaLagi: _muatUlang),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _muatUlang,
                        child: ListView(
                          padding: const EdgeInsets.only(bottom: 24),
                          children: [
                            _KartuCuaca(cuaca: hasil.cuaca),
                            _Perbandingan(suhuLuar: hasil.cuaca.suhu),
                            _PerJam(cuaca: hasil.cuaca),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _Memuat extends StatelessWidget {
  const _Memuat();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(key: Key('memuat_cuaca')),
          SizedBox(height: 12),
          Text('Mengambil suhu luar dari Open-Meteo...'),
        ],
      ),
    );
  }
}

class _TampilanGalat extends StatelessWidget {
  const _TampilanGalat({required this.galat, required this.onCobaLagi});

  final Object? galat;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    final api = galat is ApiException ? galat as ApiException : null;
    final (ikon, judul) = switch (api?.jenis) {
      JenisGalatApi.timeout => (Icons.timer_off_outlined, 'Waktu habis'),
      JenisGalatApi.offline => (Icons.wifi_off, 'Tidak ada koneksi'),
      _ => (Icons.error_outline, 'Gagal memuat suhu luar'),
    };
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 56, color: tema.colorScheme.error),
            const SizedBox(height: 12),
            Text(judul, style: tema.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(api?.pesan ?? 'Terjadi kesalahan: $galat',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('coba_lagi_cuaca'),
              onPressed: onCobaLagi,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerOffline extends StatelessWidget {
  const _BannerOffline({required this.diambil, required this.onCobaLagi});

  final DateTime diambil;
  final VoidCallback onCobaLagi;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    return Material(
      color: skema.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            Icon(Icons.cloud_off, color: skema.onTertiaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Mode offline: data tersimpan ${formatTanggalJam(diambil)}',
                key: const Key('banner_offline'),
                style: TextStyle(color: skema.onTertiaryContainer),
              ),
            ),
            TextButton(onPressed: onCobaLagi, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _KartuCuaca extends StatelessWidget {
  const _KartuCuaca({required this.cuaca});

  final CuacaLuar cuaca;

  @override
  Widget build(BuildContext context) {
    return PanelUtama(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Parepare, luar ruangan'),
                const SizedBox(height: 4),
                TeksSuhu(cuaca.suhu, key: const Key('suhu_luar'), ukuran: 60),
                const SizedBox(height: 10),
                Text('Kelembapan ${cuaca.kelembapan.round()} % · '
                    'pukul ${formatJamMenit(cuaca.waktu)}'),
              ],
            ),
          ),
          const Icon(Icons.wb_sunny_outlined, size: 44),
        ],
      ),
    );
  }
}

/// Membandingkan suhu setiap ruangan dengan suhu luar.
///
/// watch: daftar ikut berubah saat simulasi memperbarui sensor, tanpa
/// memanggil API lagi.
class _Perbandingan extends StatelessWidget {
  const _Perbandingan({required this.suhuLuar});

  final double suhuLuar;

  @override
  Widget build(BuildContext context) {
    final perangkat = context.watch<PerangkatState>();
    final skema = Theme.of(context).colorScheme;
    final lokasi = perangkat.daftarLokasi;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const JudulBagian('Dibandingkan dengan ruangan'),
        if (lokasi.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Belum ada perangkat.'),
          ),
        for (final l in lokasi)
          Builder(builder: (context) {
            final suhu = perangkat.suhuRuangan(l);
            final selisih = suhu == null ? null : suhu - suhuLuar;
            final teksSelisih = selisih == null
                ? 'Tidak ada sensor online'
                : selisih <= 0
                    ? '${formatSuhu(-selisih)} lebih dingin dari luar'
                    : '${formatSuhu(selisih)} lebih panas dari luar';
            return Card(
              child: ListTile(
                key: Key('banding_$l'),
                title: Text(l,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(teksSelisih),
                trailing: TeksSuhu(suhu,
                    ukuran: 22,
                    warna: (selisih ?? 0) > 0
                        ? skema.error
                        : skema.onSurface),
              ),
            );
          }),
      ],
    );
  }
}

/// Suhu per jam: posisi tinggi setiap angka mengikuti suhunya, sehingga
/// naik turunnya suhu sepanjang hari langsung terlihat.
class _PerJam extends StatelessWidget {
  const _PerJam({required this.cuaca});

  final CuacaLuar cuaca;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    final semuaSuhu = [for (final j in cuaca.perJam) j.suhu];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const JudulBagian('Suhu per jam hari ini'),
        // Kondisi kosong: server tidak mengirim data per jam.
        if (cuaca.perJam.isEmpty)
          const KeadaanKosong(
            ikon: Icons.schedule,
            judul: 'Data per jam tidak tersedia',
            keterangan: 'Server hanya mengirim suhu saat ini.',
          )
        else
          SizedBox(
            // Tinggi bertambah bila pengguna memperbesar huruf di HP.
            height: 100 + MediaQuery.textScalerOf(context).scale(48),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: cuaca.perJam.length,
              itemBuilder: (context, i) {
                final j = cuaca.perJam[i];
                final jamIni = j.waktu.hour == cuaca.waktu.hour;
                final terendah = semuaSuhu.reduce(min);
                final rentang = semuaSuhu.reduce(max) - terendah;
                // 0 = suhu terendah hari ini, 1 = suhu tertinggi.
                final tinggi =
                    rentang == 0 ? 0.5 : (j.suhu - terendah) / rentang;
                final warna = jamIni ? skema.onPrimary : skema.onSurface;
                return Container(
                  constraints: const BoxConstraints(minWidth: 64),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    color: jamIni ? skema.primary : null,
                    borderRadius:
                        BorderRadius.circular(AppTheme.sudutTombol),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment(0, 1 - 2 * tinggi),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(formatSuhu(j.suhu),
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: warna,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                    color: warna, shape: BoxShape.circle),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(formatJamMenit(j.waktu),
                          style: TextStyle(fontSize: 13, color: warna)),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
