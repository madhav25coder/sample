import '../../models/service_centre.dart';
import '../database/app_database.dart';

/// CRUD operations for saved service centres.
class ServiceCentreRepository {
  ServiceCentreRepository(this._database);

  final AppDatabase _database;

  Future<List<ServiceCentre>> listByUser(int userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'service_centres',
      where: 'user_id = ?',
      whereArgs: <Object?>[userId],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(ServiceCentre.fromMap).toList();
  }

  Future<ServiceCentre> insert(ServiceCentre centre) async {
    final db = await _database.database;
    final id = await db.insert('service_centres', centre.toMap());
    return centre.copyWith(id: id);
  }

  Future<void> update(ServiceCentre centre) async {
    if (centre.id == null) {
      throw ArgumentError('Cannot update a service centre without an id.');
    }
    final db = await _database.database;
    final count = await db.update(
      'service_centres',
      centre.toMap()..remove('id'),
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[centre.id, centre.userId],
    );
    if (count == 0) {
      throw StateError('Service centre not found.');
    }
  }

  Future<void> delete(int id, int userId) async {
    final db = await _database.database;
    await db.delete(
      'service_centres',
      where: 'id = ? AND user_id = ?',
      whereArgs: <Object?>[id, userId],
    );
  }
}
