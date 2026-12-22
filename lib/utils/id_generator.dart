import 'dart:math';

final Random _acak = Random();

/// Membuat id unik dari waktu sekarang ditambah angka acak.
///
/// Kegunaan: id berupa teks agar dapat dipakai sebagai primary key SQLite
/// (Tahap 2) sekaligus id dokumen Firestore (Tahap 4).
String buatId() {
  final waktu = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final acak = _acak.nextInt(1 << 20).toRadixString(36).padLeft(4, '0');
  return '$waktu$acak';
}
