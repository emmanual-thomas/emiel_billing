import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';
import '../models/business_profile.dart';
import '../models/invoice_number_config.dart';

class BusinessRepository {
  BusinessRepository(this._dbHelper);

  final DatabaseHelper _dbHelper;

  Future<BusinessProfile> getProfile() async {
    final db = await _dbHelper.database;
    final rows = await db.query('business_profile', where: 'id = 1', limit: 1);
    if (rows.isEmpty) {
      return const BusinessProfile(
        businessName: 'Emiel Events & Co.',
        phone: '',
        email: '',
        address: '',
        website: '',
        invoiceFooter: '',
        defaultTerms: '',
      );
    }
    return BusinessProfile.fromMap(rows.first);
  }

  Future<void> saveProfile(BusinessProfile profile) async {
    final db = await _dbHelper.database;
    await db.insert(
      'business_profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<InvoiceNumberConfig> getInvoiceNumberConfig() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'invoice_number_config',
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) {
      return const InvoiceNumberConfig();
    }
    return InvoiceNumberConfig.fromMap(rows.first);
  }

  Future<void> saveInvoiceNumberConfig(InvoiceNumberConfig config) async {
    final db = await _dbHelper.database;
    await db.insert(
      'invoice_number_config',
      config.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
