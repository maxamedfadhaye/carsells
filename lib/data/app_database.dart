import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'dart:math';

import 'database_factory_initializer.dart';
import 'password_hasher.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  Database? _database;
  Future<Database>? _openingDatabase;

  Future<Database> get database async {
    if (_database != null) return _database!;
    return _openingDatabase ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    await initializeDatabaseFactory();
    final path = p.join(await getDatabasesPath(), 'autohub_marketplace.db');
    _database = await openDatabase(
      path,
      version: 2,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS car_images(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              car_id INTEGER NOT NULL, image_path TEXT NOT NULL,
              FOREIGN KEY(car_id) REFERENCES cars(id) ON DELETE CASCADE
            )
          ''');
          await _migrateBundledCarImages(db);
        }
      },
      onCreate: (db, version) async {
        const adminEmail = String.fromEnvironment('AUTOHUB_ADMIN_EMAIL');
        const adminPassword = String.fromEnvironment('AUTOHUB_ADMIN_PASSWORD');
        if (adminEmail.isEmpty != adminPassword.isEmpty) {
          throw StateError(
            'Set both AUTOHUB_ADMIN_EMAIL and AUTOHUB_ADMIN_PASSWORD to '
            'provision the local administrator.',
          );
        }
        final hasAdmin = adminEmail.isNotEmpty;
        final salt = List<int>.generate(
          24,
          (_) => Random.secure().nextInt(256),
        ).map((value) => value.toRadixString(16).padLeft(2, '0')).join();
        final bootstrapPassword = hasAdmin
            ? adminPassword
            : List<int>.generate(
                48,
                (_) => Random.secure().nextInt(256),
              ).join();
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL, email TEXT NOT NULL UNIQUE,
            phone TEXT NOT NULL, password_hash TEXT NOT NULL,
            password_salt TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'customer',
            photo_path TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE cars(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL, brand TEXT NOT NULL, model TEXT NOT NULL,
            year INTEGER NOT NULL, price REAL NOT NULL, mileage INTEGER NOT NULL,
            transmission TEXT NOT NULL, fuel TEXT NOT NULL, engine TEXT NOT NULL,
            description TEXT NOT NULL, location TEXT NOT NULL,
            seller_phone TEXT NOT NULL, seller_id INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'Pending', category TEXT NOT NULL,
            image TEXT NOT NULL, created_at TEXT NOT NULL,
            FOREIGN KEY(seller_id) REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE car_images(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            car_id INTEGER NOT NULL, image_path TEXT NOT NULL,
            FOREIGN KEY(car_id) REFERENCES cars(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE favorites(
            user_id INTEGER NOT NULL, car_id INTEGER NOT NULL,
            PRIMARY KEY(user_id, car_id),
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY(car_id) REFERENCES cars(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE purchase_requests(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL, car_id INTEGER NOT NULL,
            status TEXT NOT NULL DEFAULT 'Pending',
            created_at TEXT NOT NULL,
            FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
            FOREIGN KEY(car_id) REFERENCES cars(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE categories(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE
          )
        ''');
        await db.insert('users', {
          'name': hasAdmin ? 'AutoHub Administrator' : 'AutoHub Catalog',
          'email': hasAdmin
              ? adminEmail.trim().toLowerCase()
              : 'catalog@autohub.local',
          'phone': '+1 555 0100',
          'password_hash': PasswordHasher.hash(bootstrapPassword, salt),
          'password_salt': salt,
          'role': hasAdmin ? 'admin' : 'seller',
        });
        for (final category in const [
          'Sedan',
          'SUV',
          'Pickup',
          'Hatchback',
          'Luxury',
          'Sports Cars',
          'Electric Cars',
          'Trucks',
        ]) {
          await db.insert('categories', {'name': category});
        }
        final cars = [
          _seed(
            'Toyota Land Cruiser',
            'Toyota',
            'Land Cruiser',
            2023,
            87900,
            'SUV',
            'assets/images/cars/toyota/land_cruiser/land_cruiser.jpg',
          ),
          _seed(
            'Mercedes-Benz G-Class',
            'Mercedes-Benz',
            'G-Class',
            2022,
            134500,
            'Luxury',
            'assets/images/cars/mercedes_benz/e_class/e_class.jpg',
          ),
          _seed(
            'BMW 5 Series',
            'BMW',
            '5 Series',
            2024,
            62500,
            'Sedan',
            'assets/images/cars/bmw/5_series/5_series.jpg',
          ),
          _seed(
            'Range Rover Sport',
            'Land Rover',
            'Range Rover Sport',
            2023,
            112000,
            'SUV',
            'assets/images/cars/land_rover/range_rover/range_rover.jpg',
          ),
          _seed(
            'Toyota Hilux',
            'Toyota',
            'Hilux',
            2022,
            45900,
            'Pickup',
            'assets/images/cars/toyota/hilux/hilux.jpg',
          ),
          _seed(
            'Lexus ES 350',
            'Lexus',
            'ES 350',
            2023,
            52700,
            'Luxury',
            'assets/images/cars/lexus/es_350/es_350.jpg',
          ),
          _seed(
            'Nissan Patrol',
            'Nissan',
            'Patrol',
            2021,
            68400,
            'SUV',
            'assets/images/cars/nissan/patrol/patrol.jpg',
          ),
          _seed(
            'Hyundai Tucson',
            'Hyundai',
            'Tucson',
            2022,
            32900,
            'SUV',
            'assets/images/cars/hyundai/tucson/tucson.jpg',
          ),
          _seed(
            'Toyota Corolla',
            'Toyota',
            'Corolla',
            2023,
            26800,
            'Sedan',
            'assets/images/cars/toyota/corolla/corolla.jpg',
          ),
          _seed(
            'Toyota Land Cruiser Prado',
            'Toyota',
            'Prado',
            2022,
            62400,
            'SUV',
            'assets/images/cars/toyota/prado/prado.jpg',
          ),
          _seed(
            'Kia Sorento',
            'Kia',
            'Sorento',
            2022,
            35900,
            'SUV',
            'assets/images/cars/kia/sorento/sorento.jpg',
          ),
          _seed(
            'Honda CR-V',
            'Honda',
            'CR-V',
            2024,
            33900,
            'SUV',
            'assets/images/cars/honda/cr_v/cr_v.jpg',
          ),
        ];
        for (final car in cars) {
          final carId = await db.insert('cars', {
            ...car,
            'seller_id': 1,
            'seller_phone': '+1 555 0100',
            'status': 'Available',
            'description': 'Carefully inspected and maintained. Contact our team to arrange a viewing and learn more.',
            'mileage': 12500,
            'transmission': 'Automatic',
            'fuel': 'Petrol',
            'engine': '3.5L',
            'location': 'Los Angeles, CA',
            'created_at': DateTime.now().toIso8601String(),
          });
          await db.insert('car_images', {
            'car_id': carId,
            'image_path': car['image'],
          });
        }
      },
    );
    return _database!;
  }

  static Future<void> _migrateBundledCarImages(Database db) async {
    final rows = await db.query(
      'cars',
      columns: ['id', 'brand', 'model', 'image'],
      where: 'image LIKE ?',
      whereArgs: ['http%'],
    );
    for (final row in rows) {
      final asset = _bundledImageFor(
        '${row['brand']} ${row['model']}'.toLowerCase(),
      );
      if (asset == null) continue;

      final carId = row['id'] as int;
      await db.update(
        'cars',
        {'image': asset},
        where: 'id = ?',
        whereArgs: [carId],
      );
      final existingPhoto = await db.query(
        'car_images',
        columns: ['id'],
        where: 'car_id = ? AND image_path = ?',
        whereArgs: [carId, asset],
        limit: 1,
      );
      if (existingPhoto.isEmpty) {
        await db.insert('car_images', {
          'car_id': carId,
          'image_path': asset,
        });
      }
    }
  }

  static String? _bundledImageFor(String name) {
    if (name.contains('prado')) {
      return 'assets/images/cars/toyota/prado/prado.jpg';
    }
    if (name.contains('land cruiser')) {
      return 'assets/images/cars/toyota/land_cruiser/land_cruiser.jpg';
    }
    if (name.contains('hilux')) {
      return 'assets/images/cars/toyota/hilux/hilux.jpg';
    }
    if (name.contains('corolla')) {
      return 'assets/images/cars/toyota/corolla/corolla.jpg';
    }
    if (name.contains('mercedes')) {
      return 'assets/images/cars/mercedes_benz/e_class/e_class.jpg';
    }
    if (name.contains('bmw')) {
      return 'assets/images/cars/bmw/5_series/5_series.jpg';
    }
    if (name.contains('range rover') || name.contains('land rover')) {
      return 'assets/images/cars/land_rover/range_rover/range_rover.jpg';
    }
    if (name.contains('lexus')) {
      return 'assets/images/cars/lexus/es_350/es_350.jpg';
    }
    if (name.contains('patrol')) {
      return 'assets/images/cars/nissan/patrol/patrol.jpg';
    }
    if (name.contains('hyundai')) {
      return 'assets/images/cars/hyundai/tucson/tucson.jpg';
    }
    if (name.contains('kia')) {
      return 'assets/images/cars/kia/sorento/sorento.jpg';
    }
    if (name.contains('honda')) {
      return 'assets/images/cars/honda/cr_v/cr_v.jpg';
    }
    return null;
  }

  static Map<String, Object> _seed(
    String title,
    String brand,
    String model,
    int year,
    double price,
    String category,
    String image,
  ) => {
    'title': title,
    'brand': brand,
    'model': model,
    'year': year,
    'price': price,
    'category': category,
    'image': image,
  };
}
