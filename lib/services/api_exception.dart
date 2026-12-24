import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Jenis kegagalan saat memanggil REST API.
enum JenisGalatApi { timeout, offline, server, format }

/// Kegagalan REST API dengan pesan yang siap ditampilkan ke pengguna.
///
/// Kegunaan: halaman cukup menangkap satu jenis exception, lalu memilih
/// ikon dan pesan sesuai [jenis].
class ApiException implements Exception {
  const ApiException(this.jenis, this.pesan, {this.statusCode});

  const ApiException.timeout()
      : this(JenisGalatApi.timeout,
            'Server tidak merespons. Periksa koneksi lalu coba lagi.');

  const ApiException.offline()
      : this(JenisGalatApi.offline, 'Tidak ada koneksi internet.');

  const ApiException.format()
      : this(JenisGalatApi.format, 'Format data dari server tidak dikenali.');

  /// Status HTTP selain yang diharapkan, misalnya 404 atau 503.
  ApiException.server(int status, String aksi)
      : this(JenisGalatApi.server, 'Gagal $aksi: server membalas HTTP $status.',
            statusCode: status);

  final JenisGalatApi jenis;
  final String pesan;
  final int? statusCode;

  @override
  String toString() => 'ApiException($jenis, $statusCode): $pesan';
}

/// Header JSON untuk setiap request.
const Map<String, String> headerJson = {
  'Accept': 'application/json',
  'Content-Type': 'application/json; charset=UTF-8',
};

/// Menjalankan [request] dengan batas waktu [batas], lalu mengubah error
/// jaringan menjadi [ApiException].
///
/// - Lebih lama dari [batas]: [JenisGalatApi.timeout].
/// - Tidak ada internet (DNS gagal, koneksi terputus): [JenisGalatApi.offline].
Future<http.Response> kirimDenganBatasWaktu(
    Future<http.Response> Function() request, Duration batas) async {
  try {
    return await request().timeout(batas);
  } on TimeoutException {
    throw const ApiException.timeout();
  } on SocketException {
    throw const ApiException.offline();
  } on http.ClientException {
    throw const ApiException.offline();
  }
}

/// Mengubah teks JSON menjadi object Dart; teks yang bukan JSON (misalnya
/// halaman HTML error) menjadi [JenisGalatApi.format].
Object? bacaJson(String body) {
  try {
    return jsonDecode(body);
  } on FormatException {
    throw const ApiException.format();
  }
}
