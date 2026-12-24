import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/log_kejadian.dart';
import '../services/sinkron_service.dart';
import '../utils/format.dart';
import '../widgets/keadaan_kosong.dart';
import 'dasbor_page.dart';

/// Data Cloud: status sinkronisasi dan log di Firestore secara realtime.
///
/// Kegunaan: syarat Tahap 4 "Firestore per pengguna secara realtime".
/// StreamBuilder mendengarkan `users/{uid}/log`; bila log ditambah dari
/// HP lain atau dihapus dari Firebase Console, daftar langsung berubah
/// tanpa memuat ulang halaman.
class CloudPage extends StatefulWidget {
  const CloudPage({super.key});

  @override
  State<CloudPage> createState() => _CloudPageState();
}

class _CloudPageState extends State<CloudPage> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    final sinkron = context.read<SinkronService>();
    // includeMetadataChanges: banner "dari cache" ikut diperbarui saat
    // koneksi putus atau tersambung kembali.
    _stream =
        sinkron.queryLogCloud?.snapshots(includeMetadataChanges: true);
    sinkron.perbaruiJumlahTertunda();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Cloud')),
      body: Column(
        children: [
          const _StatusSinkron(),
          const Divider(height: 1),
          Expanded(
            child: _stream == null
                ? const KeadaanKosong(
                    ikon: Icons.cloud_off,
                    judul: 'Belum masuk',
                    keterangan: 'Masuk akun untuk melihat data cloud.',
                  )
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return KeadaanKosong(
                          ikon: Icons.error_outline,
                          judul: 'Gagal membaca Firestore',
                          keterangan: '${snapshot.error}',
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                            child: CircularProgressIndicator(
                                key: Key('memuat_cloud')));
                      }
                      final data = snapshot.data!;
                      if (data.docs.isEmpty) {
                        return const KeadaanKosong(
                          ikon: Icons.cloud_queue,
                          judul: 'Belum ada log di cloud',
                          keterangan: 'Log dikirim ke Firestore saat sinkron.',
                        );
                      }
                      return Column(
                        children: [
                          if (data.metadata.isFromCache)
                            const ListTile(
                              key: Key('cloud_dari_cache'),
                              dense: true,
                              leading: Icon(Icons.cloud_off),
                              title: Text('Offline: menampilkan salinan '
                                  'Firestore yang tersimpan di HP'),
                            ),
                          Expanded(
                            child: ListView.separated(
                              itemCount: data.docs.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, i) =>
                                  _BarisLog(dokumen: data.docs[i]),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _BarisLog extends StatelessWidget {
  const _BarisLog({required this.dokumen});

  final QueryDocumentSnapshot<Map<String, dynamic>> dokumen;

  @override
  Widget build(BuildContext context) {
    LogKejadian log;
    try {
      log = LogKejadian.fromFirestore(dokumen.id, dokumen.data());
    } catch (_) {
      return ListTile(
        leading: const Icon(Icons.help_outline),
        title: Text('Dokumen ${dokumen.id} tidak dikenali'),
      );
    }
    return ListTile(
      key: Key('cloud_${log.id}'),
      leading: Icon(ikonLog(log.jenis)),
      title: Text(log.pesan),
      subtitle: Text('${log.lokasi} · ${formatTanggalJam(log.waktu)}'),
      // Belum diterima server: masih di antrean Firestore di HP ini.
      trailing: dokumen.metadata.hasPendingWrites
          ? const Tooltip(
              message: 'Menunggu dikirim',
              child: Icon(Icons.schedule_send_outlined))
          : null,
    );
  }
}

/// Ringkasan sinkron: akun, perubahan tertunda, waktu terakhir, tombol.
class _StatusSinkron extends StatelessWidget {
  const _StatusSinkron();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SinkronService>();
    final tema = Theme.of(context);
    final terakhir = s.terakhirBerhasil;
    final keterangan = [
      if (s.jumlahTertunda == 0)
        'Semua perubahan tersimpan di cloud'
      else
        '${s.jumlahTertunda} perubahan menunggu dikirim',
      if (terakhir != null) 'Sinkron terakhir ${formatJam(terakhir)}',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.pengguna?.email ?? '-', style: tema.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(keterangan, key: const Key('status_sinkron')),
          if (s.galat != null) ...[
            const SizedBox(height: 4),
            Text(s.galat!, style: TextStyle(color: tema.colorScheme.error)),
          ],
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            key: const Key('sinkronkan_sekarang'),
            onPressed: s.sedangSinkron ? null : s.sinkronkan,
            icon: s.sedangSinkron
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.sync),
            label: const Text('Sinkronkan sekarang'),
          ),
        ],
      ),
    );
  }
}
