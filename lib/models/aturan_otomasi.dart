/// Aturan otomasi pendingin untuk satu ruangan.
///
/// Kegunaan: menyimpan set point suhu dan saklar otomasi. Bila suhu
/// ruangan melampaui [setPoint] dan aturan [aktif], pendingin di ruangan
/// itu dinyalakan; bila suhu turun sampai [batasMati], pendingin
/// dimatikan lagi.
class AturanOtomasi {
  const AturanOtomasi({
    required this.id,
    required this.lokasi,
    required this.setPoint,
    this.aktif = true,
    this.histeresis = 1.0,
  });

  /// Rentang set point yang boleh dipilih pada slider.
  static const double setPointMin = 16;
  static const double setPointMaks = 35;

  final String id;

  /// Ruangan yang diatur; satu lokasi hanya punya satu aturan.
  final String lokasi;

  /// Batas suhu (°C). Di atas nilai ini suhu dianggap terlalu panas.
  final double setPoint;

  /// Saklar otomasi. Bila false, pendingin tidak dikendalikan aplikasi,
  /// tetapi kejadian suhu tinggi tetap dicatat di log.
  final bool aktif;

  /// Selisih suhu di bawah set point sebelum pendingin dimatikan.
  ///
  /// Kegunaan: mencegah pendingin menyala-mati terus-menerus saat suhu
  /// naik turun sedikit di sekitar set point.
  final double histeresis;

  /// Suhu saat pendingin dimatikan kembali.
  double get batasMati => setPoint - histeresis;

  AturanOtomasi copyWith({
    String? lokasi,
    double? setPoint,
    bool? aktif,
    double? histeresis,
  }) {
    return AturanOtomasi(
      id: id,
      lokasi: lokasi ?? this.lokasi,
      setPoint: setPoint ?? this.setPoint,
      aktif: aktif ?? this.aktif,
      histeresis: histeresis ?? this.histeresis,
    );
  }

  /// Map untuk SQLite (Tahap 2) dan Firestore (Tahap 4).
  Map<String, Object?> toMap() => {
        'id': id,
        'lokasi': lokasi,
        'set_point': setPoint,
        'aktif': aktif ? 1 : 0,
        'histeresis': histeresis,
      };

  factory AturanOtomasi.fromMap(Map<String, Object?> map) => AturanOtomasi(
        id: map['id'] as String,
        lokasi: map['lokasi'] as String,
        setPoint: (map['set_point'] as num).toDouble(),
        aktif: map['aktif'] == 1,
        histeresis: (map['histeresis'] as num).toDouble(),
      );

  /// Isi dokumen Firestore `users/{uid}/aturan/{id}` (Tahap 4).
  Map<String, Object?> toFirestore() => {
        'lokasi': lokasi,
        'setPoint': setPoint,
        'aktif': aktif,
        'histeresis': histeresis,
      };

  /// Kebalikan [toFirestore]: [id] diambil dari nama dokumen.
  factory AturanOtomasi.fromFirestore(String id, Map<String, dynamic> data) =>
      AturanOtomasi(
        id: id,
        lokasi: data['lokasi'] as String,
        setPoint: (data['setPoint'] as num).toDouble(),
        aktif: data['aktif'] as bool,
        histeresis: (data['histeresis'] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      other is AturanOtomasi &&
      other.id == id &&
      other.lokasi == lokasi &&
      other.setPoint == setPoint &&
      other.aktif == aktif &&
      other.histeresis == histeresis;

  @override
  int get hashCode => Object.hash(id, lokasi, setPoint, aktif, histeresis);
}
