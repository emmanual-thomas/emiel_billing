import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const int _dbVersion = 1;
  static const String _dbName = 'emiel_billing.db';

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  /// Allows injecting a test database (e.g. sqflite_common_ffi inMemoryDatabasePath).
  Future<void> initForTest(Database db) async {
    _database = db;
  }

  Future<void> closeDatabase() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
  }

  Future<String> getDatabasePath() async {
    final dbPath = await getDatabasesPath();
    return p.join(dbPath, _dbName);
  }

  Future<Database> _initDatabase() async {
    final path = await getDatabasePath();
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createSchemaAndSeed,
      onUpgrade: upgradeSchema,
    );
  }

  static Future<void> createSchemaAndSeed(Database db, int version) async {
    await db.transaction((txn) async {
      // 1. Business Profile
      await txn.execute('''
        CREATE TABLE business_profile (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          business_name TEXT NOT NULL,
          logo_path TEXT,
          phone TEXT NOT NULL DEFAULT '',
          email TEXT NOT NULL DEFAULT '',
          address TEXT NOT NULL DEFAULT '',
          website TEXT NOT NULL DEFAULT '',
          invoice_footer TEXT NOT NULL DEFAULT '',
          default_terms TEXT NOT NULL DEFAULT '',
          primary_color INTEGER NOT NULL DEFAULT 4286332653,
          secondary_color INTEGER NOT NULL DEFAULT 4289170426,
          theme_mode TEXT NOT NULL DEFAULT 'system',
          default_discount_type TEXT NOT NULL DEFAULT 'fixed',
          default_discount_value REAL NOT NULL DEFAULT 0
        )
      ''');

      // 2. Service Categories
      await txn.execute('''
        CREATE TABLE service_categories (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL UNIQUE
        )
      ''');

      // 3. Services
      await txn.execute('''
        CREATE TABLE services (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT '',
          category TEXT NOT NULL,
          default_price REAL NOT NULL,
          unit_type TEXT NOT NULL DEFAULT 'per event',
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      // 4. Packages
      await txn.execute('''
        CREATE TABLE packages (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT '',
          category TEXT NOT NULL,
          custom_price REAL,
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      // 5. Package Items
      await txn.execute('''
        CREATE TABLE package_items (
          id TEXT PRIMARY KEY,
          package_id TEXT NOT NULL,
          service_id TEXT,
          service_name TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT '',
          unit_type TEXT NOT NULL DEFAULT 'per event',
          unit_price REAL NOT NULL,
          quantity REAL NOT NULL DEFAULT 1,
          is_custom INTEGER NOT NULL DEFAULT 0,
          sort_order INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (package_id) REFERENCES packages (id) ON DELETE CASCADE
        )
      ''');

      // 6. Customers
      await txn.execute('''
        CREATE TABLE customers (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          phone TEXT NOT NULL,
          email TEXT NOT NULL DEFAULT '',
          address TEXT NOT NULL DEFAULT '',
          notes TEXT NOT NULL DEFAULT '',
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      // 7. Invoices (Independent snapshot)
      await txn.execute('''
        CREATE TABLE invoices (
          id TEXT PRIMARY KEY,
          invoice_number TEXT NOT NULL UNIQUE,
          invoice_date TEXT NOT NULL,
          status TEXT NOT NULL DEFAULT 'draft',
          customer_id TEXT,
          customer_name TEXT NOT NULL,
          customer_phone TEXT NOT NULL DEFAULT '',
          customer_email TEXT NOT NULL DEFAULT '',
          customer_address TEXT NOT NULL DEFAULT '',
          event_name TEXT NOT NULL DEFAULT '',
          event_type TEXT NOT NULL DEFAULT '',
          event_date TEXT NOT NULL DEFAULT '',
          event_venue TEXT NOT NULL DEFAULT '',
          event_notes TEXT NOT NULL DEFAULT '',
          subtotal REAL NOT NULL DEFAULT 0,
          discount_type TEXT NOT NULL DEFAULT 'fixed',
          discount_value REAL NOT NULL DEFAULT 0,
          discount_amount REAL NOT NULL DEFAULT 0,
          grand_total REAL NOT NULL DEFAULT 0,
          notes TEXT NOT NULL DEFAULT '',
          terms TEXT NOT NULL DEFAULT '',
          footer TEXT NOT NULL DEFAULT '',
          pdf_path TEXT,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');

      // 8. Invoice Items (Independent snapshot)
      await txn.execute('''
        CREATE TABLE invoice_items (
          id TEXT PRIMARY KEY,
          invoice_id TEXT NOT NULL,
          service_id TEXT,
          package_id TEXT,
          package_group_id TEXT,
          package_name TEXT,
          is_package_customised INTEGER NOT NULL DEFAULT 0,
          is_package_discount_line INTEGER NOT NULL DEFAULT 0,
          service_name TEXT NOT NULL,
          description TEXT NOT NULL DEFAULT '',
          unit_type TEXT NOT NULL DEFAULT 'per event',
          unit_price REAL NOT NULL,
          quantity REAL NOT NULL,
          total_price REAL NOT NULL,
          sort_order INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (invoice_id) REFERENCES invoices (id) ON DELETE CASCADE
        )
      ''');

      // 9. Invoice Number Configuration
      await txn.execute('''
        CREATE TABLE invoice_number_config (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          prefix TEXT NOT NULL DEFAULT 'INV-',
          next_number INTEGER NOT NULL DEFAULT 1001,
          padding INTEGER NOT NULL DEFAULT 4
        )
      ''');

      await txn.execute(
        'CREATE INDEX idx_services_category ON services (category)',
      );
      await txn.execute(
        'CREATE INDEX idx_package_items_pkg ON package_items (package_id)',
      );
      await txn.execute(
        'CREATE INDEX idx_invoice_items_inv ON invoice_items (invoice_id)',
      );
      await txn.execute(
        'CREATE INDEX idx_invoices_status ON invoices (status)',
      );

      await _seedInitialData(txn);
    });
  }

  static Future<void> upgradeSchema(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Future schema migrations go here.
  }

  static Future<void> _seedInitialData(Transaction txn) async {
    final now = DateTime.now().toIso8601String();

    await txn.insert('business_profile', {
      'id': 1,
      'business_name': 'Emiel Event Planners',
      'logo_path': null,
      'phone': '+91 98765 43210',
      'email': 'hello@emielevents.in',
      'address': '42 Celebration Avenue, MG Road, Bengaluru 560001',
      'website': 'www.emielevents.in',
      'invoice_footer':
          'Thank you for trusting Emiel Events & Co. with your special occasion!',
      'default_terms':
          '1. 50% advance payment is required to confirm booking.\n2. Remaining balance is due on or before the event date.\n3. Any additional services requested on-site will be billed separately.',
      'primary_color': 0xFF7C3AED,
      'secondary_color': 0xFFA78BFA,
      'theme_mode': 'system',
      'default_discount_type': 'fixed',
      'default_discount_value': 0.0,
    });

    await txn.insert('invoice_number_config', {
      'id': 1,
      'prefix': 'INV-',
      'next_number': 1001,
      'padding': 4,
    });

    final categories = [
      {'id': 'cat_media', 'name': 'Media & Production'},
      {'id': 'cat_decor', 'name': 'Decor & Floral'},
      {'id': 'cat_catering', 'name': 'Catering & Hospitality'},
      {'id': 'cat_tech', 'name': 'Audio & Lighting'},
      {'id': 'cat_planning', 'name': 'Planning & Logistics'},
    ];
    for (final cat in categories) {
      await txn.insert('service_categories', cat);
    }

    final sampleServices = [
      {
        'id': 'srv_photo',
        'name': 'Photography',
        'description':
            'Candid and traditional event photography with edited high-res gallery',
        'category': 'Media & Production',
        'default_price': 15000.0,
        'unit_type': 'per event',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_video',
        'name': 'Videography',
        'description':
            '4K cinematic highlight film and full-length event coverage',
        'category': 'Media & Production',
        'default_price': 20000.0,
        'unit_type': 'per event',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_catering',
        'name': 'Catering',
        'description': 'Multi-cuisine buffet setup with service staff',
        'category': 'Catering & Hospitality',
        'default_price': 850.0,
        'unit_type': 'per person',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_stage',
        'name': 'Stage Decoration',
        'description':
            'Custom themed stage backdrop, seating, and entry arch styling',
        'category': 'Decor & Floral',
        'default_price': 25000.0,
        'unit_type': 'per event',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_lighting',
        'name': 'Lighting',
        'description':
            'Ambient uplighting, fairy lights, and stage spotlight rigging',
        'category': 'Audio & Lighting',
        'default_price': 10000.0,
        'unit_type': 'per day',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_sound',
        'name': 'Sound System',
        'description':
            'Line-array PA speakers, wireless mics, and DJ console setup',
        'category': 'Audio & Lighting',
        'default_price': 8000.0,
        'unit_type': 'per day',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_wedding_plan',
        'name': 'Wedding Planning',
        'description':
            'End-to-end vendor management, timeline, and ritual planning',
        'category': 'Planning & Logistics',
        'default_price': 35000.0,
        'unit_type': 'per event',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_coord',
        'name': 'Event Coordination',
        'description': 'On-site event day coordinator and hospitality team',
        'category': 'Planning & Logistics',
        'default_price': 12000.0,
        'unit_type': 'per day',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_transport',
        'name': 'Transportation',
        'description': 'Guest shuttle vans and bridal luxury car logistics',
        'category': 'Planning & Logistics',
        'default_price': 6500.0,
        'unit_type': 'per day',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
      {
        'id': 'srv_floral',
        'name': 'Floral Decoration',
        'description':
            'Fresh exotic flower arrangements for mandap, tables, and aisle',
        'category': 'Decor & Floral',
        'default_price': 18000.0,
        'unit_type': 'per event',
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      },
    ];
    for (final srv in sampleServices) {
      await txn.insert('services', srv);
    }

    // Sample Package: Premium Wedding Package (₹78,000 individual -> ₹70,000 custom)
    await txn.insert('packages', {
      'id': 'pkg_premium_wedding',
      'name': 'Premium Wedding Package',
      'description':
          'Complete wedding production bundle covering photography, 4K film, stage decor, lighting, and sound.',
      'category': 'Wedding',
      'custom_price': 70000.0,
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });

    final pkgItems = [
      {
        'id': 'pki_1',
        'package_id': 'pkg_premium_wedding',
        'service_id': 'srv_photo',
        'service_name': 'Photography',
        'description':
            'Candid and traditional event photography with edited high-res gallery',
        'unit_type': 'per event',
        'unit_price': 15000.0,
        'quantity': 1.0,
        'is_custom': 0,
        'sort_order': 0,
      },
      {
        'id': 'pki_2',
        'package_id': 'pkg_premium_wedding',
        'service_id': 'srv_video',
        'service_name': 'Videography',
        'description':
            '4K cinematic highlight film and full-length event coverage',
        'unit_type': 'per event',
        'unit_price': 20000.0,
        'quantity': 1.0,
        'is_custom': 0,
        'sort_order': 1,
      },
      {
        'id': 'pki_3',
        'package_id': 'pkg_premium_wedding',
        'service_id': 'srv_stage',
        'service_name': 'Stage Decoration',
        'description':
            'Custom themed stage backdrop, seating, and entry arch styling',
        'unit_type': 'per event',
        'unit_price': 25000.0,
        'quantity': 1.0,
        'is_custom': 0,
        'sort_order': 2,
      },
      {
        'id': 'pki_4',
        'package_id': 'pkg_premium_wedding',
        'service_id': 'srv_lighting',
        'service_name': 'Lighting',
        'description':
            'Ambient uplighting, fairy lights, and stage spotlight rigging',
        'unit_type': 'per day',
        'unit_price': 10000.0,
        'quantity': 1.0,
        'is_custom': 0,
        'sort_order': 3,
      },
      {
        'id': 'pki_5',
        'package_id': 'pkg_premium_wedding',
        'service_id': 'srv_sound',
        'service_name': 'Sound System',
        'description':
            'Line-array PA speakers, wireless mics, and DJ console setup',
        'unit_type': 'per day',
        'unit_price': 8000.0,
        'quantity': 1.0,
        'is_custom': 0,
        'sort_order': 4,
      },
    ];
    for (final item in pkgItems) {
      await txn.insert('package_items', item);
    }
  }

  /// Exports all 9 tables into a portable JSON string for backup.
  Future<String> exportBackupJson() async {
    final db = await database;
    final tables = [
      'business_profile',
      'service_categories',
      'services',
      'packages',
      'package_items',
      'customers',
      'invoices',
      'invoice_items',
      'invoice_number_config',
    ];
    final data = <String, dynamic>{
      'version': _dbVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'tables': <String, dynamic>{},
    };
    for (final table in tables) {
      data['tables'][table] = await db.query(table);
    }
    return jsonEncode(data);
  }

  /// Restores all 9 tables atomically from a JSON backup string.
  Future<void> restoreBackupJson(String jsonString) async {
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final tablesData = decoded['tables'] as Map<String, dynamic>?;
    if (tablesData == null) {
      throw const FormatException('Invalid backup file format.');
    }

    final db = await database;
    await db.transaction((txn) async {
      // Clear in reverse dependency order
      await txn.delete('invoice_items');
      await txn.delete('invoices');
      await txn.delete('package_items');
      await txn.delete('packages');
      await txn.delete('services');
      await txn.delete('service_categories');
      await txn.delete('customers');
      await txn.delete('business_profile');
      await txn.delete('invoice_number_config');

      const insertOrder = [
        'business_profile',
        'invoice_number_config',
        'service_categories',
        'services',
        'packages',
        'package_items',
        'customers',
        'invoices',
        'invoice_items',
      ];
      for (final table in insertOrder) {
        final rows = tablesData[table] as List<dynamic>? ?? [];
        for (final row in rows) {
          await txn.insert(
            table,
            Map<String, dynamic>.from(row as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  /// Clears all user data and re-seeds default configuration.
  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('invoice_items');
      await txn.delete('invoices');
      await txn.delete('package_items');
      await txn.delete('packages');
      await txn.delete('services');
      await txn.delete('service_categories');
      await txn.delete('customers');
      await txn.delete('business_profile');
      await txn.delete('invoice_number_config');
      await _seedInitialData(txn);
    });
  }
}
