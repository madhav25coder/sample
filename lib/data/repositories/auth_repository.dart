import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';

import '../../models/user_profile.dart';
import '../database/app_database.dart';

/// Error with a message that is safe to show directly to the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Local, offline account management. Passwords are hashed with
/// PBKDF2-HMAC-SHA256 using a unique random salt per user.
class AuthRepository {
  AuthRepository(this._database);

  final AppDatabase _database;

  static const int _iterations = 10000;
  static const int _keyLength = 32;

  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final db = await _database.database;
    final normalizedEmail = email.trim().toLowerCase();
    final existing = await db.query(
      'users',
      columns: <String>['id'],
      where: 'email = ?',
      whereArgs: <Object?>[normalizedEmail],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw const AuthException('An account with this email already exists.');
    }

    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final now = DateTime.now().toUtc();
    final profile = UserProfile(
      fullName: fullName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      passwordHash: hash,
      passwordSalt: salt,
      createdAt: now,
      updatedAt: now,
    );

    try {
      final id = await db.insert('users', profile.toMap());
      return profile.copyWith(id: id);
    } on DatabaseException catch (error) {
      if (error.toString().toUpperCase().contains('UNIQUE')) {
        throw const AuthException('An account with this email already exists.');
      }
      throw const AuthException('Could not create your account. Please try again.');
    }
  }

  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: <Object?>[email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('Incorrect email or password.');
    }
    final user = UserProfile.fromMap(rows.first);
    final candidate = _hashPassword(password, user.passwordSalt);
    if (!_constantTimeEquals(candidate, user.passwordHash)) {
      throw const AuthException('Incorrect email or password.');
    }
    return user;
  }

  Future<UserProfile?> getById(int userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: <Object?>[userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  Future<UserProfile> updateProfile({
    required int userId,
    required String fullName,
    required String phone,
  }) async {
    final db = await _database.database;
    final updated = await db.update(
      'users',
      <String, Object?>{
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
    if (updated == 0) {
      throw const AuthException('Your account could not be found.');
    }
    final user = await getById(userId);
    if (user == null) {
      throw const AuthException('Your account could not be found.');
    }
    return user;
  }

  Future<void> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: <Object?>[userId],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException('Your account could not be found.');
    }
    final user = UserProfile.fromMap(rows.first);
    final candidate = _hashPassword(currentPassword, user.passwordSalt);
    if (!_constantTimeEquals(candidate, user.passwordHash)) {
      throw const AuthException('Your current password is incorrect.');
    }
    final salt = _generateSalt();
    final hash = _hashPassword(newPassword, salt);
    await db.update(
      'users',
      <String, Object?>{
        'password_hash': hash,
        'password_salt': salt,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[userId],
    );
  }

  /// Offline recovery: verifies the registered email + phone pair before
  /// allowing a new password to be set.
  Future<void> resetPassword({
    required String email,
    required String phone,
    required String newPassword,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: <Object?>[email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const AuthException(
        'We could not verify that email and phone number.',
      );
    }
    final user = UserProfile.fromMap(rows.first);
    if (_digitsOnly(user.phone) != _digitsOnly(phone)) {
      throw const AuthException(
        'We could not verify that email and phone number.',
      );
    }
    final salt = _generateSalt();
    final hash = _hashPassword(newPassword, salt);
    await db.update(
      'users',
      <String, Object?>{
        'password_hash': hash,
        'password_salt': salt,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[user.id],
    );
  }

  String _digitsOnly(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

  static String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// PBKDF2-HMAC-SHA256 (single 32-byte block, which is enough for a
  /// 256-bit derived key).
  static String _hashPassword(String password, String salt) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final firstInput = <int>[
      ...utf8.encode(salt),
      0,
      0,
      0,
      1,
    ];
    var block = hmac.convert(firstInput).bytes;
    final derived = List<int>.from(block);
    for (var i = 1; i < _iterations; i++) {
      block = hmac.convert(block).bytes;
      for (var j = 0; j < derived.length; j++) {
        derived[j] ^= block[j];
      }
    }
    return base64UrlEncode(derived.take(_keyLength).toList());
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
