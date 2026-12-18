import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models.dart';
import 'app_database.dart';
import 'password_hasher.dart';

class MarketplaceRepository {
  MarketplaceRepository(AppDatabase database)
      : _openDatabase = MarketplaceRepository._appDatabaseOpener(database);
  MarketplaceRepository.forTesting(Database database)
      : _openDatabase = MarketplaceRepository._fixedDatabaseOpener(database);

  final Future<Database> Function() _openDatabase;

  Future<AppUser?> restoreSession() async {
    final id = (await SharedPreferences.getInstance()).getInt('session_user_id');
    if (id == null) return null;
    final rows = await (await _openDatabase())
        .query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return AppUser.fromMap(rows.first);
  }

  static Future<Database> Function() _appDatabaseOpener(AppDatabase database) =>
      () => database.database;

  static Future<Database> Function() _fixedDatabaseOpener(Database database) =>
      () async => database;

  Future<AppUser> login(String email, String password, bool remember) async {
    final db = await _openDatabase();
    final rows = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty ||
        PasswordHasher.hash(
              password,
              rows.first['password_salt'] as String,
            ) !=
            rows.first['password_hash']) {
      throw const FormatException('Email or password is incorrect.');
    }
    final user = AppUser.fromMap(rows.first);
    final prefs = await SharedPreferences.getInstance();
    if (remember) {
      await prefs.setInt('session_user_id', user.id);
    } else {
      await prefs.remove('session_user_id');
    }
    return user;
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
    String? photoPath,
  }) async {
    final salt = List<int>.generate(24, (_) => Random.secure().nextInt(256))
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    final db = await _openDatabase();
    final id = await db.insert('users', {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'password_hash': PasswordHasher.hash(password, salt),
      'password_salt': salt,
      'role': role == 'Seller' ? 'seller' : 'customer',
      'photo_path': photoPath,
    });
    final user = AppUser(
      id: id,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      role: role == 'Seller' ? 'seller' : 'customer',
      photoPath: photoPath,
    );
    await (await SharedPreferences.getInstance()).setInt('session_user_id', id);
    return user;
  }

  Future<void> logout() async =>
      (await SharedPreferences.getInstance()).remove('session_user_id');

  Future<List<Car>> cars({
    String query = '',
    String category = 'All',
    String sort = 'Newest',
    String? brand,
    double? minPrice,
    double? maxPrice,
    int? minYear,
    int? maxYear,
    int? ownerId,
    bool availableOnly = false,
  }) async {
    final db = await _openDatabase();
    final clauses = <String>[];
    final args = <Object?>[];
    if (query.trim().isNotEmpty) {
      clauses.add('(title LIKE ? OR brand LIKE ? OR model LIKE ?)');
      args.addAll(List.filled(3, '%${query.trim()}%'));
    }
    if (category != 'All') {
      clauses.add('category = ?');
      args.add(category);
    }
    if (brand != null && brand != 'Any brand') {
      clauses.add('brand = ?');
      args.add(brand);
    }
    if (minPrice != null) {
      clauses.add('price >= ?');
      args.add(minPrice);
    }
    if (maxPrice != null) {
      clauses.add('price <= ?');
      args.add(maxPrice);
    }
    if (minYear != null) {
      clauses.add('year >= ?');
      args.add(minYear);
    }
    if (maxYear != null) {
      clauses.add('year <= ?');
      args.add(maxYear);
    }
    if (ownerId != null) {
      clauses.add('seller_id = ?');
      args.add(ownerId);
      clauses.add("status != 'Inactive'");
    }
    if (availableOnly) clauses.add("status = 'Available'");
    final order = sort == 'Price: low to high'
        ? 'price ASC'
        : sort == 'Price: high to low'
            ? 'price DESC'
            : 'created_at DESC';
    final rows = await db.query(
      'cars',
      where: clauses.isEmpty ? null : clauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: order,
    );
    final results = <Car>[];
    for (final row in rows) {
      final imageRows = await db.query(
        'car_images',
        columns: ['image_path'],
        where: 'car_id = ?',
        whereArgs: [row['id']],
        orderBy: 'id',
      );
      results.add(Car.fromMap({
        ...row,
        'images': imageRows.map((image) => image['image_path'] as String).toList(),
      }));
    }
    return results;
  }

  Future<void> saveCar(Map<String, Object?> values,
      {int? id, required int ownerId, required bool isAdmin}) async {
    final db = await _openDatabase();
    final paths = (values.remove('image_paths') as List<String>?) ?? [];
    await db.transaction((txn) async {
      if (id == null) {
        final carId = await txn.insert('cars', values);
        for (final path in paths) {
          await txn.insert('car_images', {'car_id': carId, 'image_path': path});
        }
      } else {
        final existing = await txn.query('cars',
            columns: ['seller_id'], where: 'id = ?', whereArgs: [id], limit: 1);
        if (existing.isEmpty ||
            (!isAdmin && existing.first['seller_id'] != ownerId)) {
          throw StateError('You may only manage your own listings.');
        }
        await txn.update('cars', values, where: 'id = ?', whereArgs: [id]);
        if (paths.isNotEmpty) {
          await txn.delete('car_images', where: 'car_id = ?', whereArgs: [id]);
          for (final path in paths) {
            await txn.insert('car_images', {'car_id': id, 'image_path': path});
          }
        }
      }
    });
  }

  Future<void> deleteCar(int id,
      {required int ownerId, required bool isAdmin}) async {
    final db = await _openDatabase();
    final rows = await db.query('cars',
        columns: ['seller_id'], where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty || (!isAdmin && rows.first['seller_id'] != ownerId)) {
      throw StateError('You may only manage your own listings.');
    }
    await db.delete('cars', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setCarStatus(int id, String status,
      {required int ownerId, required bool isAdmin}) async {
    final db = await _openDatabase();
    final rows = await db.query('cars',
        columns: ['seller_id'], where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty || (!isAdmin && rows.first['seller_id'] != ownerId)) {
      throw StateError('You may only manage your own listings.');
    }
    await db.update(
        'cars',
        {'status': status},
        where: 'id = ?',
        whereArgs: [id],
      );
  }

  Future<Set<int>> favorites(int userId) async {
    final rows = await (await _openDatabase()).query(
      'favorites',
      columns: ['car_id'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return rows.map((row) => row['car_id'] as int).toSet();
  }

  Future<void> toggleFavorite(int userId, int carId) async {
    final db = await _openDatabase();
    final rows = await db.query(
      'favorites',
      where: 'user_id = ? AND car_id = ?',
      whereArgs: [userId, carId],
    );
    if (rows.isEmpty) {
      await db.insert('favorites', {'user_id': userId, 'car_id': carId});
    } else {
      await db.delete(
        'favorites',
        where: 'user_id = ? AND car_id = ?',
        whereArgs: [userId, carId],
      );
    }
  }

  Future<void> requestPurchase(int userId, int carId) async {
    final db = await _openDatabase();
    await db.transaction((txn) async {
      final changed = await txn.update(
        'cars',
        {'status': 'Reserved'},
        where: "id = ? AND status = 'Available'",
        whereArgs: [carId],
      );
      if (changed == 0) {
        throw const FormatException('This vehicle is no longer available.');
      }
      await txn.insert('purchase_requests', {
        'user_id': userId,
        'car_id': carId,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<List<AppUser>> users() async {
    final rows = await (await _openDatabase()).query(
      'users',
      columns: ['id', 'name', 'email', 'phone', 'role', 'photo_path'],
      orderBy: 'name',
    );
    return rows.map(AppUser.fromMap).toList();
  }

  Future<void> setUserRole(int userId, String role) async {
    if (role != 'customer' && role != 'seller') {
      throw ArgumentError.value(role, 'role', 'Unsupported role');
    }
    await (await _openDatabase()).update(
      'users',
      {'role': role},
      where: 'id = ? AND role != ?',
      whereArgs: [userId, 'admin'],
    );
  }

  Future<List<Map<String, Object?>>> requests(
    int userId, {
    bool admin = false,
    bool asBuyer = false,
  }) async {
    final db = await _openDatabase();
    return db.rawQuery('''
      SELECT r.id, r.status, r.created_at, c.title, c.image, u.name AS buyer
      FROM purchase_requests r
      JOIN cars c ON c.id = r.car_id
      JOIN users u ON u.id = r.user_id
      ${admin ? '' : asBuyer ? 'WHERE r.user_id = ?' : 'WHERE c.seller_id = ?'}
      ORDER BY r.created_at DESC
    ''', admin ? null : [userId]);
  }

  Future<void> updateRequestStatus(int requestId, int userId, String status,
      {required bool admin}) async {
    final db = await _openDatabase();
    await db.transaction((txn) async {
      final rows = await txn.rawQuery('''
        SELECT r.car_id, c.seller_id
        FROM purchase_requests r JOIN cars c ON c.id = r.car_id
        WHERE r.id = ?
      ''', [requestId]);
      if (rows.isEmpty ||
          (!admin && rows.first['seller_id'] != userId)) {
        throw StateError('You may only manage requests for your listings.');
      }
      await txn.update('purchase_requests', {'status': status},
          where: 'id = ?', whereArgs: [requestId]);
      if (status == 'Declined') {
        await txn.update('cars', {'status': 'Available'},
            where: 'id = ?', whereArgs: [rows.first['car_id']]);
      } else if (status == 'Approved') {
        await txn.update('cars', {'status': 'Reserved'},
            where: 'id = ?', whereArgs: [rows.first['car_id']]);
      }
    });
  }

  Future<AppUser> updateProfile({
    required int id,
    required String name,
    required String phone,
  }) async {
    final db = await _openDatabase();
    await db.update(
      'users',
      {'name': name.trim(), 'phone': phone.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
    final rows = await db.query(
      'users',
      columns: ['id', 'name', 'email', 'phone', 'role', 'photo_path'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return AppUser.fromMap(rows.first);
  }

  Future<void> changePassword({
    required int id,
    required String currentPassword,
    required String newPassword,
  }) async {
    final db = await _openDatabase();
    final rows = await db.query(
      'users',
      columns: ['password_hash', 'password_salt'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty ||
        PasswordHasher.hash(
              currentPassword,
              rows.first['password_salt'] as String,
            ) !=
            rows.first['password_hash']) {
      throw const FormatException('Current password is incorrect.');
    }
    final salt = List<int>.generate(24, (_) => Random.secure().nextInt(256))
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    await db.update(
      'users',
      {
        'password_salt': salt,
        'password_hash': PasswordHasher.hash(newPassword, salt),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Map<String, int>> statistics() async {
    final db = await _openDatabase();
    final users = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users')) ?? 0;
    final cars = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM cars')) ?? 0;
    final available = Sqflite.firstIntValue(
            await db.rawQuery("SELECT COUNT(*) FROM cars WHERE status = 'Available'")) ??
        0;
    final sold = Sqflite.firstIntValue(
            await db.rawQuery("SELECT COUNT(*) FROM cars WHERE status = 'Sold'")) ??
        0;
    final reserved = Sqflite.firstIntValue(
            await db.rawQuery("SELECT COUNT(*) FROM cars WHERE status = 'Reserved'")) ??
        0;
    return {
      'users': users,
      'cars': cars,
      'available': available,
      'sold': sold,
      'reserved': reserved,
    };
  }
}
