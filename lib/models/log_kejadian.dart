/// Jenis kejadian yang dicatat di log.
enum JenisLog {
  /// Suhu ruangan naik melewati set point.
  suhuTinggi('Suhu tinggi'),

  /// Suhu ruangan turun kembali ke set point atau di bawahnya.
  suhuNormal('Suhu normal'),

  /// Pendingin dinyalakan otomatis oleh aturan.
  pendinginNyala('Pendingin menyala'),

  /// Pendingin dimatikan otomatis oleh aturan.
  pendinginMati('Pendingin mati');

  const JenisLog(this.label);

  /// Teks pada chip filter halaman Log.
  final String label;
}

/// Satu catatan kejadian di sebuah ruangan.
///
/// Kegunaan: riwayat yang dapat dibaca petugas lab, misalnya kapan suhu
/// melampaui set point dan kapan pendingin menyala. Pada Tahap 4 log ini
/// juga dikirim ke Firestore dan memicu notifikasi FCM.
class LogKejadian {
  const LogKejadian({
    required this.id,
    required this.waktu,
    required this.lokasi,
    required this.jenis,
    required this.suhu,
    required this.setPoint,
    required this.pesan,
    this.terkirim = false,
  });

  final String id;
  final DateTime waktu;
  final String lokasi;
  final JenisLog jenis;

  /// Suhu ruangan saat kejadian terjadi.
  final double suhu;

  /// Set point yang berlaku saat itu, untuk pembanding.
  final double setPoint;

  /// Kalimat yang ditampilkan di daftar log.
  final String pesan;

  /// True bila laporan kejadian ini sudah diterima server (POST, Tahap 3).
  final bool terkirim;

  /// Salinan log yang ditandai sudah dilaporkan.
  LogKejadian sudahTerkirim() => LogKejadian(
        id: id,
        waktu: waktu,
        lokasi: lokasi,
        jenis: jenis,
        suhu: suhu,
        setPoint: setPoint,
        pesan: pesan,
        terkirim: true,
      );

  /// Isi body JSON saat laporan dikirim ke server (POST `/posts`).
  Map<String, dynamic> toJson() => {
        'idLog': id,
        'waktu': waktu.toIso8601String(),
        'lokasi': lokasi,
        'jenis': jenis.name,
        'suhu': suhu,
        'setPoint': setPoint,
        'pesan': pesan,
      };

  /// Isi dokumen Firestore `users/{uid}/log/{id}` (Tahap 4).
  Map<String, Object?> toFirestore() => {
        'waktu': waktu.millisecondsSinceEpoch,
        'lokasi': lokasi,
        'jenis': jenis.name,
        'suhu': suhu,
        'setPoint': setPoint,
        'pesan': pesan,
        'terkirim': terkirim,
      };

  /// Kebalikan [toFirestore]: [id] diambil dari nama dokumen.
  factory LogKejadian.fromFirestore(String id, Map<String, dynamic> data) =>
      LogKejadian(
        id: id,
        waktu:
            DateTime.fromMillisecondsSinceEpoch((data['waktu'] as num).toInt()),
        lokasi: data['lokasi'] as String,
        jenis: JenisLog.values.byName(data['jenis'] as String),
        suhu: (data['suhu'] as num).toDouble(),
        setPoint: (data['setPoint'] as num).toDouble(),
        pesan: data['pesan'] as String,
        terkirim: data['terkirim'] == true,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'waktu': waktu.millisecondsSinceEpoch,
        'lokasi': lokasi,
        'jenis': jenis.name,
        'suhu': suhu,
        'set_point': setPoint,
        'pesan': pesan,
        'terkirim': terkirim ? 1 : 0,
      };

  factory LogKejadian.fromMap(Map<String, Object?> map) => LogKejadian(
        id: map['id'] as String,
        waktu: DateTime.fromMillisecondsSinceEpoch(map['waktu'] as int),
        lokasi: map['lokasi'] as String,
        jenis: JenisLog.values.byName(map['jenis'] as String),
        suhu: (map['suhu'] as num).toDouble(),
        setPoint: (map['set_point'] as num).toDouble(),
        pesan: map['pesan'] as String,
        // Baris dari skema versi 1 belum punya kolom ini.
        terkirim: map['terkirim'] == 1,
      );

  @override
  bool operator ==(Object other) =>
      other is LogKejadian &&
      other.id == id &&
      other.waktu == waktu &&
      other.lokasi == lokasi &&
      other.jenis == jenis &&
      other.suhu == suhu &&
      other.setPoint == setPoint &&
      other.pesan == pesan &&
      other.terkirim == terkirim;

  @override
  int get hashCode =>
      Object.hash(id, waktu, lokasi, jenis, suhu, setPoint, pesan, terkirim);
}
