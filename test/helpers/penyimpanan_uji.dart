import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:smart_room/storage/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Membuka database SQLite di laptop memakai sqflite_common_ffi, karena
/// plugin sqflite asli hanya berjalan di Android/iOS.
///
/// Bawaannya database di memori yang kosong. Isi [path] dengan berkas
/// sementara untuk menguji data yang tetap ada setelah database ditutup
/// lalu dibuka lagi.
Future<AppDatabase> bukaDatabaseUji({
  String path = inMemoryDatabasePath,
  bool isiContoh = false,
  DateTime Function()? jam,
}) {
  // Menyiapkan library SQLite untuk laptop.
  sqfliteFfiInit();
  // Mengarahkan openDatabase() milik sqflite ke versi laptop, sehingga
  // kode AppDatabase yang diuji sama persis dengan yang berjalan di HP.
  databaseFactory = databaseFactoryFfiNoIsolate;
  return AppDatabase.buka(
    path: path,
    isiContoh: isiContoh,
    jam: jam ?? DateTime.now,
  );
}

/// Mengganti penyimpanan shared_preferences dengan versi di memori yang
/// kosong, sehingga setiap test mulai dari kondisi bersih.
void pakaiPreferensiUji() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}
