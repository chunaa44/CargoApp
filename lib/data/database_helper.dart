import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static Future<void> upgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      // Keep the original rows if a tracking code conflicts across devices.
      await db.execute('CREATE TABLE cargo_v1 AS SELECT * FROM cargo');
      await db.execute(
        'CREATE TABLE history_v1 AS SELECT * FROM cargo_status_history',
      );
      await db.execute(
        "ALTER TABLE users ADD COLUMN name TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        "ALTER TABLE cargo ADD COLUMN description TEXT NOT NULL DEFAULT ''",
      );
      await db.execute(
        "ALTER TABLE cargo ADD COLUMN synced INTEGER NOT NULL DEFAULT 0",
      );
    }
  }

  static Future<Database> open({DatabaseFactory? factory}) async {
    final engine = factory ?? databaseFactory;
    final file = factory == null
        ? path.join(await engine.getDatabasesPath(), 'cargo.db')
        : inMemoryDatabasePath;
    return engine.openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: 2,
        onUpgrade: upgrade,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await db.execute("""CREATE TABLE users(
 id TEXT PRIMARY KEY NOT NULL,
 name TEXT NOT NULL DEFAULT '', phone TEXT NOT NULL UNIQUE,
 role TEXT NOT NULL CHECK(role IN ('user','admin')))""");
          await db.execute("""CREATE TABLE cargo(
 id TEXT PRIMARY KEY NOT NULL,
 user_id TEXT NOT NULL REFERENCES users(id),
 tracking_code TEXT NOT NULL UNIQUE COLLATE NOCASE,
 description TEXT NOT NULL DEFAULT '', synced INTEGER NOT NULL DEFAULT 0, status TEXT NOT NULL,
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
