import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static Future<Database> open({DatabaseFactory? factory}) async {
    final engine = factory ?? databaseFactory;
    final file = factory == null
        ? path.join(await engine.getDatabasesPath(), 'cargo.db')
        : inMemoryDatabasePath;
    return engine.openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute("""CREATE TABLE users(
 id TEXT PRIMARY KEY NOT NULL,
 phone TEXT NOT NULL UNIQUE,
 role TEXT NOT NULL CHECK(role IN ('user','admin')))""");
          await db.execute("""CREATE TABLE cargo(
 id TEXT PRIMARY KEY NOT NULL,
 user_id TEXT NOT NULL REFERENCES users(id),
 tracking_code TEXT NOT NULL UNIQUE COLLATE NOCASE,
 status TEXT NOT NULL,
 weight_kg REAL CHECK(weight_kg > 0 AND weight_kg <= 1000))""");
          await db.execute('CREATE INDEX cargo_owner ON cargo(user_id)');
          await db.execute("""CREATE TABLE cargo_status_history(
 id INTEGER PRIMARY KEY,
 cargo_id TEXT NOT NULL REFERENCES cargo(id) ON DELETE CASCADE,
 status TEXT NOT NULL,
 changed_at TEXT NOT NULL,
 UNIQUE(cargo_id,status))""");
          await db.execute(
            'CREATE INDEX history_order ON cargo_status_history(cargo_id,id)',
          );
        },
      ),
    );
  }
}
