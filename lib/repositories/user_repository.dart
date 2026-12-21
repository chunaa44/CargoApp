import 'package:sqflite/sqflite.dart';

import '../models/app_user.dart';

class UserRepository {
  final Database db;
  UserRepository(this.db);

  Future<AppUser?> find(String id) async {
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : AppUser.fromMap(rows.single);
  }

  Future<void> save(AppUser user) => db.transaction((txn) async {
    final count = await txn.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
    if (count == 0) await txn.insert('users', user.toMap());
  });
}
