import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/event_package.dart';
import '../models/package_item.dart';

class PackageRepository {
  PackageRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<List<EventPackage>> getPackages({bool activeOnly = false}) async {
    final db = await _dbHelper.database;
    final pkgRows = await db.query(
      'packages',
      where: activeOnly ? 'is_active = 1' : null,
      orderBy: 'name ASC',
    );
    if (pkgRows.isEmpty) return [];

    final itemRows = await db.query(
      'package_items',
      orderBy: 'sort_order ASC',
    );
    final itemsByPkg = <String, List<PackageItem>>{};
    for (final row in itemRows) {
      final item = PackageItem.fromMap(row);
      itemsByPkg.putIfAbsent(item.packageId, () => []).add(item);
    }

    return pkgRows
        .map(
          (row) => EventPackage.fromMap(
            row,
            items: itemsByPkg[row['id'] as String] ?? const [],
          ),
        )
        .toList();
  }

  Future<EventPackage?> getPackageById(String id) async {
    final db = await _dbHelper.database;
    final pkgRows = await db.query('packages', where: 'id = ?', whereArgs: [id]);
    if (pkgRows.isEmpty) return null;
    final itemRows = await db.query(
      'package_items',
      where: 'package_id = ?',
      whereArgs: [id],
      orderBy: 'sort_order ASC',
    );
    return EventPackage.fromMap(
      pkgRows.first,
      items: itemRows.map(PackageItem.fromMap).toList(),
    );
  }

  Future<void> savePackage(EventPackage pkg) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'packages',
        pkg.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete(
        'package_items',
        where: 'package_id = ?',
        whereArgs: [pkg.id],
      );
      for (var i = 0; i < pkg.items.length; i++) {
        final item = pkg.items[i].copyWith(
          packageId: pkg.id,
          sortOrder: i,
        );
        await txn.insert(
          'package_items',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<void> toggleActive(String id, bool isActive) async {
    final db = await _dbHelper.database;
    await db.update(
      'packages',
      {
        'is_active': isActive ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deletePackage(String id) async {
    final db = await _dbHelper.database;
    await db.delete('packages', where: 'id = ?', whereArgs: [id]);
  }
}
