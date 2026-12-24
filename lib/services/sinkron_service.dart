import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/aturan_otomasi.dart';
import '../models/log_kejadian.dart';
import '../models/perangkat.dart';
import '../state/log_state.dart';
import '../state/otomasi_state.dart';
import '../state/perangkat_state.dart';
import '../storage/app_database.dart';
import '../storage/preferensi_storage.dart';
import '../storage/sinkron_dao.dart';
import 'auth_service.dart';

/// Sinkronisasi offline-first antara SQLite dan Firestore (Tahap 4).
///
/// Kegunaan: aplikasi tetap membaca dan menulis SQLite (cepat dan tetap
/// jalan tanpa internet). Kelas ini:
/// 1. mengirim baris `sinkron = 0` ke `users/{uid}/perangkat|aturan|log`
///    setiap [interval] dan saat tombol "Sinkronkan sekarang" ditekan;
/// 2. mendengarkan Firestore secara realtime (snapshots), sehingga
///    perubahan dari HP lain atau dari Console langsung masuk ke SQLite
///    dan ke state;
/// 3. memisahkan data per akun di HP yang sama.
class SinkronService extends ChangeNotifier {
  SinkronService({
    required this._firestore,
    required this._database,
    required this._preferensi,
    required this._perangkat,
    required this._otomasi,
    required this._log,
    this.interval = const Duration(minutes: 1),
    this.batasWaktu = const Duration(seconds: 15),
    DateTime Function()? jam,
  }) : _jam = jam ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final AppDatabase _database;
  final PreferensiStorage _preferensi;
  final PerangkatState _perangkat;
  final OtomasiState _otomasi;
  final LogState _log;

  /// Jarak sinkron otomatis; null berarti hanya manual (dipakai test).
  final Duration? interval;

  /// Batas tunggu balasan server. Saat offline, Firestore menyimpan
  /// penulisan di antreannya sendiri dan mengirimnya ketika online.
  final Duration batasWaktu;
  final DateTime Function() _jam;

  Pengguna? _pengguna;

  /// True setelah kepemilikan data lokal dipastikan (lihat
  /// [_siapkanDataLokal]); sebelum itu tidak ada data yang dikirim.
  bool _siap = false;

  /// Naik setiap [berhenti], agar snapshot yang datang terlambat dari
  /// sesi lama tidak ditulis ke SQLite.
  int _generasi = 0;
  Timer? _timer;
  final List<StreamSubscription<Object?>> _langganan = [];
  bool _sedangSinkron = false;
  DateTime? _terakhir;
  String? _galat;
  int _tertunda = 0;

  SinkronDao get _dao => _database.sinkron;

  Pengguna? get pengguna => _pengguna;
  bool get sedangSinkron => _sedangSinkron;

  /// Waktu terakhir semua perubahan berhasil diterima server.
  DateTime? get terakhirBerhasil => _terakhir;

  /// Pesan bila sinkron terakhir gagal (misalnya offline).
  String? get galat => _galat;

  /// Jumlah perubahan lokal yang belum tersimpan di Firestore.
  int get jumlahTertunda => _tertunda;

  DocumentReference<Map<String, dynamic>> _dokumenPengguna(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _koleksi(
          String uid, String nama) =>
      _dokumenPengguna(uid).collection(nama);

  /// Query 30 log terbaru milik pengguna untuk StreamBuilder di halaman
  /// Data Cloud; null bila belum ada yang masuk.
  Query<Map<String, dynamic>>? get queryLogCloud {
    final uid = _pengguna?.uid;
    if (uid == null) return null;
    return _koleksi(uid, 'log').orderBy('waktu', descending: true).limit(30);
  }

  /// Dipanggil AuthGate setelah pengguna masuk.
  Future<void> mulai(Pengguna pengguna) async {
    if (_pengguna?.uid == pengguna.uid) return;
    berhenti();
    _pengguna = pengguna;
    _siap = false;
    notifyListeners();
    await _persiapan(pengguna);
  }

  Future<void> _persiapan(Pengguna pengguna) async {
    try {
      await _siapkanDataLokal(pengguna.uid);
    } catch (e) {
      // Misalnya server tidak terjangkau. Data lokal tidak diubah sama
      // sekali; dicoba lagi saat tombol "Sinkronkan sekarang" ditekan.
      _galat = 'Gagal memeriksa data cloud. Tekan "Sinkronkan sekarang" '
          'saat online.';
      notifyListeners();
      return;
    }
    if (_pengguna?.uid != pengguna.uid) return; // sudah keluar
    _siap = true;
    _dengarkanCloud(pengguna.uid);
    final jeda = interval;
    if (jeda != null) {
      _timer = Timer.periodic(jeda, (_) => sinkronkan());
    }
    await sinkronkan();
  }

  /// Menghentikan timer dan listener (misalnya saat AuthGate dibuang).
  void berhenti() {
    _generasi++;
    _timer?.cancel();
    _timer = null;
    for (final l in _langganan) {
      l.cancel();
    }
    _langganan.clear();
  }

  /// Keluar akun: kirim perubahan terakhir, lalu hapus data akun dari HP
  /// dan isi lagi data contoh. Data akun tetap aman di Firestore.
  Future<void> akhiri() async {
    if (_pengguna == null) return;
    if (_siap) {
      await sinkronkan();
      berhenti();
      await _database.kosongkanDataPengguna(jam: _jam);
      await _preferensi.simpanUidDataLokal(null);
      await _muatUlangSemua();
    } else {
      // Kepemilikan belum dipastikan: data lokal bukan milik akun ini.
      berhenti();
    }
    _pengguna = null;
    _siap = false;
    _tertunda = await _dao.jumlahTertunda();
    _terakhir = null;
    _galat = null;
    notifyListeners();
  }

  /// Menentukan nasib data di SQLite saat [uid] masuk.
  ///
  /// - Data lokal milik [uid]: dipakai dan perubahannya dikirim.
  /// - Data lokal belum milik siapa pun (baru dipasang) dan cloud [uid]
  ///   masih kosong: data lokal diambil alih dan dikirim ke cloud.
  /// - Selain itu (cloud sudah berisi, atau data lokal milik akun lain):
  ///   data lokal dihapus lalu diisi dari cloud lewat listener.
  Future<void> _siapkanDataLokal(String uid) async {
    final pemilik = await _preferensi.bacaUidDataLokal();
    if (pemilik == uid) return;

    // Source.server: jawaban harus dari server, bukan dari cache HP.
    Future<bool> kosong(String koleksi) async =>
        (await _koleksi(uid, koleksi)
                .limit(1)
                .get(const GetOptions(source: Source.server))
                .timeout(batasWaktu))
            .docs
            .isEmpty;
    final cloudKosong = await kosong('perangkat') && await kosong('aturan');
    if (pemilik != null || !cloudKosong) {
      await _database.kosongkanDataPengguna(isiContoh: cloudKosong, jam: _jam);
      await _muatUlangSemua();
    }
    await _preferensi.simpanUidDataLokal(uid);
  }

  /// Mengirim semua perubahan lokal ke Firestore.
  ///
  /// Mengembalikan jumlah perubahan yang masih tertunda (0 = semua
  /// tersimpan di cloud).
  Future<int> sinkronkan() async {
    final pengguna = _pengguna;
    if (pengguna == null || _sedangSinkron) return _tertunda;
    if (!_siap) {
      // Pemeriksaan awal sempat gagal (offline): ulangi dulu.
      await _persiapan(pengguna);
      return _tertunda;
    }
    _sedangSinkron = true;
    _galat = null;
    notifyListeners();
    try {
      await _unggah(pengguna);
      _terakhir = _jam();
    } on TimeoutException {
      _galat = 'Belum tersambung ke server. Perubahan tetap tersimpan di HP '
          'dan dikirim otomatis saat online.';
    } on FirebaseException catch (e) {
      _galat = 'Gagal sinkron: ${e.message ?? e.code}';
    }
    _tertunda = await _dao.jumlahTertunda();
    _sedangSinkron = false;
    notifyListeners();
    return _tertunda;
  }

  /// Menghitung ulang [jumlahTertunda] tanpa mengirim apa pun.
  Future<void> perbaruiJumlahTertunda() async {
    _tertunda = await _dao.jumlahTertunda();
    notifyListeners();
  }

  /// Menyimpan token FCM HP ini di dokumen `users/{uid}`.
  Future<void> simpanTokenFcm(String token) async {
    final uid = _pengguna?.uid;
    if (uid == null) return;
    await _tulisDokumenPengguna(uid, {'fcmToken': token});
  }

  Future<void> _tulisDokumenPengguna(
      String uid, Map<String, Object?> data) async {
    try {
      await _dokumenPengguna(uid).set({
        ...data,
        'diperbarui': _jam().millisecondsSinceEpoch,
      }, SetOptions(merge: true)).timeout(batasWaktu);
    } on TimeoutException {
      // Tetap masuk antrean Firestore dan terkirim saat online.
    }
  }

  Future<void> _unggah(Pengguna pengguna) async {
    final uid = pengguna.uid;
    await _tulisDokumenPengguna(uid, {
      if (pengguna.email != null) 'email': pengguna.email,
    });

    // 1. Penghapusan yang tertunda.
    final hapus = await _dao.daftarHapus();
    final operasi = <void Function(WriteBatch)>[];
    for (final h in hapus) {
      if (h.id == SinkronDao.semuaDokumen) {
        final semua = await _koleksi(uid, h.koleksi).get().timeout(batasWaktu);
        for (final d in semua.docs) {
          operasi.add((b) => b.delete(d.reference));
        }
      } else {
        final ref = _koleksi(uid, h.koleksi).doc(h.id);
        operasi.add((b) => b.delete(ref));
      }
    }

    // 2. Baris yang berubah (sinkron = 0), ditandai "sedang dikirim".
    final daftar = <String, List<Map<String, Object?>>>{};
    for (final entri in SinkronDao.tabelKoleksi.entries) {
      final baris = await _dao.ambilUntukDikirim(entri.value);
      daftar[entri.key] = baris;
      for (final b in baris) {
        final id = b['id'] as String;
        final isi = _keFirestore(entri.key, b);
        final ref = _koleksi(uid, entri.key).doc(id);
        operasi.add((batch) => batch.set(ref, isi));
      }
    }

    try {
      // Satu WriteBatch maksimal 500 operasi.
      for (var i = 0; i < operasi.length; i += 450) {
        final batch = _firestore.batch();
        for (final op in operasi.skip(i).take(450)) {
          op(batch);
        }
        await batch.commit().timeout(batasWaktu);
      }
    } catch (_) {
      for (final tabel in SinkronDao.tabelKoleksi.values) {
        await _dao.selesaiDikirim(tabel, berhasil: false);
      }
      rethrow;
    }
    for (final tabel in SinkronDao.tabelKoleksi.values) {
      await _dao.selesaiDikirim(tabel, berhasil: true);
    }
    for (final h in hapus) {
      await _dao.selesaiHapus(h.koleksi, h.id);
    }
  }

  /// Listener realtime untuk ketiga koleksi.
  void _dengarkanCloud(String uid) {
    final query = <String, Query<Map<String, dynamic>>>{
      'perangkat': _koleksi(uid, 'perangkat'),
      'aturan': _koleksi(uid, 'aturan'),
      'log': _koleksi(uid, 'log')
          .orderBy('waktu', descending: true)
          .limit(LogState.batasJumlah),
    };
    for (final entri in query.entries) {
      _langganan.add(entri.value.snapshots().listen(
            (snapshot) => _terapkan(entri.key, snapshot),
            onError: (Object e) {
              _galat = 'Gagal membaca data cloud: $e';
              notifyListeners();
            },
          ));
    }
  }

  Future<void> _terapkan(
      String koleksi, QuerySnapshot<Map<String, dynamic>> snapshot) async {
    // Perubahan yang belum diterima server adalah tulisan HP ini sendiri.
    if (snapshot.metadata.hasPendingWrites) return;
    final generasi = _generasi;
    final baris = <Map<String, Object?>>[];
    for (final d in snapshot.docs) {
      try {
        baris.add(_dariFirestore(koleksi, d.id, d.data()));
      } catch (_) {
        // Dokumen yang isinya tidak sesuai (misalnya diedit manual di
        // Console dengan tipe salah) dilewati agar aplikasi tidak error.
      }
    }
    if (generasi != _generasi) return; // sesi sudah berakhir
    final berubah = await _dao.terapkanDariCloud(koleksi, baris,
        lengkap: !snapshot.metadata.isFromCache);
    if (berubah == 0) return;
    switch (koleksi) {
      case 'perangkat':
        await _perangkat.muatUlang();
      case 'aturan':
        await _otomasi.muatUlang();
      case 'log':
        await _log.muatUlang();
    }
  }

  Future<void> _muatUlangSemua() async {
    await _perangkat.muatUlang();
    await _otomasi.muatUlang();
    await _log.muatUlang();
  }

  /// Baris SQLite menjadi isi dokumen Firestore.
  static Map<String, Object?> _keFirestore(
          String koleksi, Map<String, Object?> baris) =>
      switch (koleksi) {
        'perangkat' => Perangkat.fromMap(baris).toFirestore(),
        'aturan' => AturanOtomasi.fromMap(baris).toFirestore(),
        _ => LogKejadian.fromMap(baris).toFirestore(),
      };

  /// Dokumen Firestore menjadi baris SQLite.
  static Map<String, Object?> _dariFirestore(
          String koleksi, String id, Map<String, dynamic> data) =>
      switch (koleksi) {
        'perangkat' => Perangkat.fromFirestore(id, data).toMap(),
        'aturan' => AturanOtomasi.fromFirestore(id, data).toMap(),
        _ => LogKejadian.fromFirestore(id, data).toMap(),
      };

  @override
  void dispose() {
    berhenti();
    super.dispose();
  }
}
