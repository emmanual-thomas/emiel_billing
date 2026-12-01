import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/invoice.dart';
import '../models/invoice_item.dart';
import '../models/invoice_number_config.dart';

class InvoiceRepository {
  InvoiceRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<List<Invoice>> getInvoices() async {
    final db = await _dbHelper.database;
    final invRows = await db.query(
      'invoices',
      orderBy: 'created_at DESC',
    );
    if (invRows.isEmpty) return [];

    final itemRows = await db.query(
      'invoice_items',
      orderBy: 'sort_order ASC',
    );
    final itemsByInv = <String, List<InvoiceItem>>{};
    for (final row in itemRows) {
      final item = InvoiceItem.fromMap(row);
      itemsByInv.putIfAbsent(item.invoiceId, () => []).add(item);
    }

    return invRows
        .map(
          (row) => Invoice.fromMap(
            row,
            items: itemsByInv[row['id'] as String] ?? const [],
          ),
        )
        .toList();
  }

  Future<Invoice?> getInvoiceById(String id) async {
    final db = await _dbHelper.database;
    final invRows = await db.query('invoices', where: 'id = ?', whereArgs: [id]);
    if (invRows.isEmpty) return null;
    final itemRows = await db.query(
      'invoice_items',
      where: 'invoice_id = ?',
      whereArgs: [id],
      orderBy: 'sort_order ASC',
    );
    return Invoice.fromMap(
      invRows.first,
      items: itemRows.map(InvoiceItem.fromMap).toList(),
    );
  }

  Future<List<Invoice>> getInvoicesForCustomer(String customerId) async {
    final db = await _dbHelper.database;
    final invRows = await db.query(
      'invoices',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'created_at DESC',
    );
    if (invRows.isEmpty) return [];
    final results = <Invoice>[];
    for (final row in invRows) {
      final id = row['id'] as String;
      final itemRows = await db.query(
        'invoice_items',
        where: 'invoice_id = ?',
        whereArgs: [id],
        orderBy: 'sort_order ASC',
      );
      results.add(
        Invoice.fromMap(
          row,
          items: itemRows.map(InvoiceItem.fromMap).toList(),
        ),
      );
    }
    return results;
  }

  /// Atomically generates the next unique invoice number and saves the invoice + its item snapshots.
  Future<Invoice> saveInvoice(
    Invoice invoice, {
    required bool assignNewNumber,
  }) async {
    final db = await _dbHelper.database;
    return db.transaction((txn) async {
      var invoiceToSave = invoice;

      if (assignNewNumber) {
        final cfgRows = await txn.query(
          'invoice_number_config',
          where: 'id = 1',
          limit: 1,
        );
        final cfg = cfgRows.isNotEmpty
            ? InvoiceNumberConfig.fromMap(cfgRows.first)
            : const InvoiceNumberConfig();

        var candidateNum = cfg.nextNumber;
        var formatted = cfg.formatNumber(candidateNum);

        // Ensure uniqueness even if manual numbers or restored backups exist
        while (true) {
          final existing = await txn.query(
            'invoices',
            columns: ['id'],
            where: 'invoice_number = ?',
            whereArgs: [formatted],
            limit: 1,
          );
          if (existing.isEmpty) break;
          candidateNum++;
          formatted = cfg.formatNumber(candidateNum);
        }

        invoiceToSave = invoice.copyWith(invoiceNumber: formatted);
        await txn.insert(
          'invoice_number_config',
          cfg.copyWith(nextNumber: candidateNum + 1).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.insert(
        'invoices',
        invoiceToSave.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete(
        'invoice_items',
        where: 'invoice_id = ?',
        whereArgs: [invoiceToSave.id],
      );

      for (var i = 0; i < invoiceToSave.items.length; i++) {
        final item = invoiceToSave.items[i].copyWith(
          invoiceId: invoiceToSave.id,
          sortOrder: i,
        );
        await txn.insert(
          'invoice_items',
          item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      return invoiceToSave;
    });
  }

  Future<void> updateStatus(String id, String status) async {
    final db = await _dbHelper.database;
    await db.update(
      'invoices',
      {
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updatePdfPath(String id, String pdfPath) async {
    final db = await _dbHelper.database;
    await db.update(
      'invoices',
      {
        'pdf_path': pdfPath,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteInvoice(String id) async {
    final db = await _dbHelper.database;
    await db.delete('invoices', where: 'id = ?', whereArgs: [id]);
  }
}
