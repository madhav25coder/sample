import '../../models/warranty_claim.dart';
import '../database/app_database.dart';

/// CRUD operations for generated warranty claims.
class ClaimRepository {
  ClaimRepository(this._database);

  final AppDatabase _database;

  Future<List<WarrantyClaim>> listByUser(int userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'claims',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(WarrantyClaim.fromMap).toList();
  }

  Future<WarrantyClaim> insert(WarrantyClaim claim) async {
    final db = await _database.database;
    final id = await db.insert('claims', claim.toMap());
    return claim.copyWith(id: id);
  }

  Future<void> updateStatus(int id, int userId, String status) async {
    final db = await _database.database;
    await db.update(
      'claims',
      <String, Object?>{
        'status': status,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[id, userId],
    );
  }

  Future<void> delete(int id, int userId) async {
    final db = await _database.database;
    await db.delete(
      'claims',
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[id, userId],
    );
  }
}
