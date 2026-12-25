import 'package:flutter/material.dart';

import '../models/log_kejadian.dart';
import '../utils/format.dart';

/// Satu baris log kejadian.
///
/// Kegunaan: dipakai oleh Dasbor, halaman Log, dan Data Cloud agar log
/// terlihat sama di semua tempat. Suhu tinggi diberi warna peringatan.
class BarisLog extends StatelessWidget {
  const BarisLog({super.key, required this.log, this.trailing});

  final LogKejadian log;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    final penting = log.jenis == JenisLog.suhuTinggi;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor:
            penting ? skema.errorContainer : skema.surfaceContainerHighest,
        child: Icon(ikonLog(log.jenis),
            size: 20,
            color: penting ? skema.onErrorContainer : skema.onSurface),
      ),
      title: Text(log.pesan, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: Text('${log.lokasi} · ${formatTanggalJam(log.waktu)}',
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: skema.onSurfaceVariant)),
      trailing: trailing,
    );
  }
}

/// Ikon untuk setiap jenis log.
IconData ikonLog(JenisLog jenis) => switch (jenis) {
      JenisLog.suhuTinggi => Icons.local_fire_department_outlined,
      JenisLog.suhuNormal => Icons.check_circle_outline,
      JenisLog.pendinginNyala => Icons.ac_unit,
      JenisLog.pendinginMati => Icons.power_settings_new,
    };
