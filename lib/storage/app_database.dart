import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../data/contoh_data.dart';
import 'aturan_dao.dart';
import 'cache_cuaca_dao.dart';
import 'log_dao.dart';
import 'perangkat_dao.dart';
import 'sinkron_dao.dart';

/// Database SQLite lokal SmartRoom (`smart_room.db`).
///
/// Kegunaan: satu-satunya pintu ke database. Kelas ini membuat file
/// database beserta tabelnya, lalu menyediakan satu DAO (kelas berisi
/// perintah baca/tulis) untuk setiap tabel.
///
/// Perangkat, aturan otomasi, dan log kejadian disimpan di sini agar
/// tetap ada setelah aplikasi ditutup dan tetap tampil saat offline
/// (offline-first). Kolom `sinkron` bernilai 0 untuk baris yang belum
/// terkirim ke Firestore; kolom ini dipakai pada Tahap 4.
class AppDatabase {
  /// Konstruktor privat: object hanya bisa dibuat lewat [buka], sehingga
  /// database pasti sudah siap sebelum DAO dipakai.
  AppDatabase._(this.db)
      : perangkat = PerangkatDao(db),
        aturan = AturanDao(db),
        log = LogDao(db),
        cacheCuaca = CacheCuacaDao(db),
        sinkron = SinkronDao(db);

  /// Koneksi SQLite yang dipakai bersama oleh ketiga DAO.
  final Database db;

  /// DAO per tabel, dipakai oleh state: `database.perangkat.tambah(...)`.
  final PerangkatDao perangkat;
  final AturanDao aturan;
  final LogDao log;

  /// Cache suhu luar dari Open-Meteo (Tahap 3).
  final CacheCuacaDao cacheCuaca;

  /// Status sinkronisasi dengan Firestore (Tahap 4).
  final SinkronDao sinkron;

  /// Nama file database di folder data aplikasi pada perangkat.
  static const String namaFile = 'smart_room.db';

  /// Perintah SQL untuk setiap versi skema; elemen ke-0 adalah versi 1.
  ///
  /// Untuk mengubah skema (misalnya tabel `cache_cuaca` pada Tahap 3),
  /// tambahkan elemen baru di akhir daftar. Versi database ikut naik dan
  /// perangkat yang sudah terpasang hanya menjalankan perintah untuk
  /// versi yang belum dimilikinya, sehingga data lama tidak hilang.
  static const List<List<String>> migrasi = [
    [
      // Tabel perangkat (sensor suhu dan pendingin). SQLite tidak punya
      // tipe bool dan tanggal, jadi `aktif` disimpan 0/1 dan `diperbarui`
      // berupa milidetik sejak 1970.
      '''
      CREATE TABLE perangkat (
        id TEXT PRIMARY KEY,
        nama TEXT NOT NULL,
        lokasi TEXT NOT NULL,
        jenis TEXT NOT NULL,
        nilai_terakhir REAL NOT NULL,
        aktif INTEGER NOT NULL DEFAULT 1,
        diperbarui INTEGER NOT NULL,
        sinkron INTEGER NOT NULL DEFAULT 0
      )
      ''',
      // Tabel aturan otomasi. UNIQUE pada lokasi menjaga aturan "satu
      // ruangan satu set point" juga di tingkat database.
      '''
      CREATE TABLE aturan_otomasi (
        id TEXT PRIMARY KEY,
        lokasi TEXT NOT NULL UNIQUE,
        set_point REAL NOT NULL,
        aktif INTEGER NOT NULL DEFAULT 1,
        histeresis REAL NOT NULL DEFAULT 1,
        sinkron INTEGER NOT NULL DEFAULT 0
      )
      ''',
      // Tabel log kejadian. `waktu` berupa milidetik agar mudah diurutkan.
      '''
      CREATE TABLE log_kejadian (
        id TEXT PRIMARY KEY,
        waktu INTEGER NOT NULL,
        lokasi TEXT NOT NULL,
        jenis TEXT NOT NULL,
        suhu REAL NOT NULL,
        set_point REAL NOT NULL,
        pesan TEXT NOT NULL,
        sinkron INTEGER NOT NULL DEFAULT 0
      )
      ''',
      // Indeks mempercepat pengurutan log terbaru, karena log bertambah
      // terus selama simulasi berjalan.
      'CREATE INDEX idx_log_waktu ON log_kejadian (waktu)',
    ],
    // Versi 2 (Tahap 3): cache suhu luar dan status laporan kejadian.
    [
      // Hanya satu baris (CHECK id = 1) berisi respons Open-Meteo
      // terakhir dalam bentuk teks JSON.
      '''
      CREATE TABLE cache_cuaca (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        data TEXT NOT NULL,
        diambil INTEGER NOT NULL
      )
      ''',
      // Log lama otomatis bernilai 0 (belum dilaporkan), datanya tetap.
      'ALTER TABLE log_kejadian ADD COLUMN terkirim INTEGER NOT NULL '
          'DEFAULT 0',
    ],
    // Versi 3 (Tahap 4): dokumen Firestore yang harus dihapus saat online.
    // Baris yang dihapus dari SQLite tidak bisa lagi ditandai sinkron = 0,
    // jadi id-nya dicatat di sini sampai penghapusan terkirim.
    [
      '''
      CREATE TABLE hapus_tertunda (
        koleksi TEXT NOT NULL,
        id TEXT NOT NULL,
        PRIMARY KEY (koleksi, id)
      )
      ''',
    ],
  ];

  /// Versi skema saat ini, sama dengan jumlah elemen [migrasi].
  static int get versi => migrasi.length;

  /// Membuka (atau membuat) database.
  ///
  /// [path] dapat diisi saat pengujian, misalnya [inMemoryDatabasePath].
  /// Bila [isiContoh] bernilai true, data contoh (3 ruangan) dimasukkan
  /// satu kali saat database pertama kali dibuat agar dasbor tidak kosong
  /// saat aplikasi pertama dicoba.
  static Future<AppDatabase> buka({
    String? path,
    bool isiContoh = true,
    DateTime Function() jam = DateTime.now,
  }) async {
    // Tanpa path, database disimpan di folder database bawaan Android.
    final lokasi = path ?? join(await getDatabasesPath(), namaFile);
    final db = await openDatabase(
      lokasi,
      version: versi,
      // Dijalankan sekali, saat file database belum ada di perangkat.
      onCreate: (db, versiBaru) async {
        await _jalankanMigrasi(db, 0, versiBaru);
        if (isiContoh) await _isiDataContoh(db, jam());
      },
      // Dijalankan saat aplikasi diperbarui dan versi skemanya naik.
      onUpgrade: _jalankanMigrasi,
    );
    return AppDatabase._(db);
  }

  /// Menjalankan perintah SQL dari [versiLama] sampai [versiBaru].
  static Future<void> _jalankanMigrasi(
      Database db, int versiLama, int versiBaru) async {
    for (var v = versiLama; v < versiBaru; v++) {
      for (final sql in migrasi[v]) {
        await db.execute(sql);
      }
    }
  }

  /// Mengisi ketiga tabel dengan data contoh.
  ///
  /// Memakai batch: semua insert dikumpulkan lalu dikirim sekaligus,
  /// lebih cepat daripada mengirim satu per satu.
  static Future<void> _isiDataContoh(Database db, DateTime sekarang) async {
    final batch = db.batch();
    for (final p in contohPerangkat(sekarang)) {
      batch.insert(PerangkatDao.tabel, p.toMap());
    }
    for (final a in contohAturan()) {
      batch.insert(AturanDao.tabel, a.toMap());
    }
    for (final l in contohLog(sekarang)) {
      batch.insert(LogDao.tabel, l.toMap());
    }
    // noResult: id hasil insert tidak dibutuhkan, jadi tidak dikembalikan.
    await batch.commit(noResult: true);
  }

  /// Menghapus data milik akun dari HP saat keluar (Tahap 4), lalu
  /// mengisi data contoh lagi bila [isiContoh] true, sehingga akun baru
  /// tetap mulai dengan 3 ruangan contoh seperti pada pemasangan pertama.
  Future<void> kosongkanDataPengguna({
    bool isiContoh = true,
    DateTime Function() jam = DateTime.now,
  }) async {
    await sinkron.kosongkan();
    if (isiContoh) await _isiDataContoh(db, jam());
  }

  /// Menutup koneksi database; dipakai pada test untuk meniru aplikasi
  /// yang ditutup lalu dibuka lagi.
  Future<void> tutup() => db.close();
}
