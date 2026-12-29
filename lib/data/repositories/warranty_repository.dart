import '../../models/warranty.dart';
import '../database/app_database.dart';

/// CRUD operations for warranties.
class WarrantyRepository {
  WarrantyRepository(this._database);

  final AppDatabase _database;

  Future<List<Warranty>> listByUser(int userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'warranties',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(Warranty.fromMap).toList();
  }

  Future<Warranty> insert(Warranty warranty) async {
    final db = await _database.database;
    final id = await db.insert('warranties', warranty.toMap());
    return warranty.copyWith(id: id);
  }

  Future<void> update(Warranty warranty) async {
    if (warranty.id == null) {
      throw ArgumentError('Cannot update a warranty without an id.');
    }
    final db = await _database.database;
    final count = await db.update(
      'warranties',
      warranty.toMap()..remove('id'),
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[warranty.id, warranty.userId],
    );
    if (count == 0) {
      throw StateError('Warranty not found.');
    }
  }

  Future<void> delete(int id, int userId) async {
    final db = await _database.database;
    await db.delete(
      'warranties',
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[id, userId],
    );
  }

  Future<Warranty?> getById(int id, int userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'warranties',
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[id, userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Warranty.fromMap(rows.first);
  }
}
