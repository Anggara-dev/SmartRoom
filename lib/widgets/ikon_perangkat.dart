import 'package:flutter/material.dart';

import '../models/perangkat.dart';

/// Ikon bulat untuk perangkat, warnanya mengikuti status.
///
/// Kegunaan: dipakai di daftar perangkat dan halaman detail agar sensor
/// dan pendingin mudah dibedakan sekilas.
class IkonPerangkat extends StatelessWidget {
  const IkonPerangkat({super.key, required this.perangkat, this.ukuran = 20});

  final Perangkat perangkat;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    final ikon = perangkat.isSensor ? Icons.thermostat : Icons.ac_unit;
    return CircleAvatar(
      radius: ukuran,
      backgroundColor: perangkat.aktif
          ? skema.primaryContainer
          : skema.surfaceContainerHighest,
      child: Icon(
        ikon,
        size: ukuran,
        color: perangkat.aktif ? skema.onPrimaryContainer : skema.outline,
      ),
    );
  }
}
