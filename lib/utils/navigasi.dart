import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/log_kejadian.dart';
import '../pages/log_page.dart';
import '../state/log_state.dart';

/// Kunci global MaterialApp (Tahap 4).
///
/// Kegunaan: handler notifikasi FCM berjalan di luar widget, jadi tidak
/// punya BuildContext. Lewat kunci ini handler tetap bisa menampilkan
/// SnackBar dan membuka halaman.
final GlobalKey<ScaffoldMessengerState> kunciMessenger =
    GlobalKey<ScaffoldMessengerState>();
final GlobalKey<NavigatorState> kunciNavigator = GlobalKey<NavigatorState>();

/// Membuka halaman Log dengan filter "Suhu tinggi" (dari notifikasi).
void bukaLogSuhuTinggi() {
  final navigator = kunciNavigator.currentState;
  if (navigator == null) return;
  navigator.context.read<LogState>().setFilter(JenisLog.suhuTinggi);
  navigator.push(MaterialPageRoute(
    builder: (_) => Scaffold(
      appBar: AppBar(title: const Text('Log Kejadian')),
      body: const LogPage(),
    ),
  ));
}
