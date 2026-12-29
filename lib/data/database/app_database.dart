import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Owns the local SQLite database. The app is completely offline: accounts,
/// warranties, service centres, receipts metadata and claims all live here.
class AppDatabase {
  AppDatabase({
    DatabaseFactory? databaseFactoryOverride,
    this.pathOverride,
  }) : _factory = databaseFactoryOverride ?? databaseFactory;

  static const String dbName = 'warranty_wallet.db';
  static const int dbVersion = 1;

  final DatabaseFactory _factory;
  final String? pathOverride;
  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path =
        pathOverride ?? p.join(await _factory.getDatabasesPath(), dbName);
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        phone TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE warranties (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        brand TEXT NOT NULL,
        category TEXT NOT NULL,
        purchase_date TEXT NOT NULL,
        purchase_price REAL NOT NULL,
        warranty_months INTEGER NOT NULL,
        expiry_date TEXT NOT NULL,
        store_name TEXT NOT NULL DEFAULT '',
        serial_number TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        receipt_path TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE service_centres (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        brand TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        city TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE claims (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        warranty_id INTEGER NOT NULL,
        claim_number TEXT NOT NULL,
        issue_description TEXT NOT NULL,
        generated_text TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Generated',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (warranty_id) REFERENCES warranties (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_warranties_user ON warranties (user_id)',
    );
    await db.execute(
      'CREATE INDEX idx_warranties_expiry ON warranties (user_id, expiry_date)',
    );
    await db.execute(
      'CREATE INDEX idx_service_centres_user ON service_centres (user_id)',
    );
    await db.execute(
      'CREATE INDEX idx_claims_user ON claims (user_id)',
    );
    await db.execute(
      'CREATE INDEX idx_claims_warranty ON claims (warranty_id)',
    );
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null) await db.close();
  }
}
