import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/service_category.dart';
import '../models/service_item.dart';

class ServiceRepository {
  ServiceRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<List<ServiceCategory>> getCategories() async {
    final db = await _dbHelper.database;
    final rows = await db.query('service_categories', orderBy: 'name ASC');
    return rows.map(ServiceCategory.fromMap).toList();
  }

  Future<void> addCategory(ServiceCategory category) async {
    final db = await _dbHelper.database;
    await db.insert(
      'service_categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<List<ServiceItem>> getServices({bool activeOnly = false}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'services',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'name ASC',
    );
    return rows.map(ServiceItem.fromMap).toList();
  }

  Future<void> upsertService(ServiceItem service) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'services',
        service.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      // Ensure category exists in service_categories
      await txn.insert(
        'service_categories',
        {
          'id': 'cat_${service.category.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
          'name': service.category,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    });
  }

  Future<void> toggleActive(String id, bool isActive) async {
    final db = await _dbHelper.database;
    await db.update(
      'services',
      {
        'is_active': isActive ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteService(String id) async {
    final db = await _dbHelper.database;
    await db.delete('services', where: 'id = ?', whereArgs: [id]);
  }
}
