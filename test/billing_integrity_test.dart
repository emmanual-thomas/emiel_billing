import 'package:emiel_billing/data/db/database_helper.dart';
import 'package:emiel_billing/data/models/customer.dart';
import 'package:emiel_billing/data/models/invoice.dart';
import 'package:emiel_billing/data/models/invoice_item.dart';
import 'package:emiel_billing/data/models/service_item.dart';
import 'package:emiel_billing/data/repositories/business_repository.dart';
import 'package:emiel_billing/data/repositories/customer_repository.dart';
import 'package:emiel_billing/data/repositories/invoice_repository.dart';
import 'package:emiel_billing/data/repositories/package_repository.dart';
import 'package:emiel_billing/data/repositories/service_repository.dart';
import 'package:emiel_billing/features/pdf/invoice_pdf_service.dart';
import 'package:emiel_billing/providers/invoice_wizard_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late DatabaseHelper dbHelper;
  late ServiceRepository serviceRepo;
  late PackageRepository packageRepo;
  late CustomerRepository customerRepo;
  late InvoiceRepository invoiceRepo;
  late BusinessRepository businessRepo;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: DatabaseHelper.createSchemaAndSeed,
      ),
    );
    dbHelper = DatabaseHelper.instance;
    await dbHelper.initForTest(db);

    serviceRepo = ServiceRepository(dbHelper);
    packageRepo = PackageRepository(dbHelper);
    customerRepo = CustomerRepository(dbHelper);
    invoiceRepo = InvoiceRepository(dbHelper);
    businessRepo = BusinessRepository(dbHelper);
  });

  tearDown(() async {
    await dbHelper.closeDatabase();
  });

  test('TEST 1: Service price independence on historical invoices', () async {
    final services = await serviceRepo.getServices();
    final photo = services.firstWhere((s) => s.id == 'srv_photo');
    expect(photo.defaultPrice, 15000.0);

    final now = DateTime.now().toIso8601String();
    final inv1 = await invoiceRepo.saveInvoice(
      Invoice(
        id: 'inv_t1_1',
        invoiceNumber: '',
        invoiceDate: now,
        status: 'generated',
        customerName: 'Aarav',
        customerPhone: '9999999999',
        eventName: 'Aarav Wedding',
        eventType: 'Wedding',
        eventDate: now,
        eventVenue: 'Palace',
        subtotal: 15000,
        discountType: 'fixed',
        discountValue: 0,
        discountAmount: 0,
        grandTotal: 15000,
        createdAt: now,
        updatedAt: now,
        items: [
          InvoiceItem(
            id: 'ivi_t1_1',
            invoiceId: 'inv_t1_1',
            serviceId: photo.id,
            serviceName: photo.name,
            description: photo.description,
            unitType: photo.unitType,
            unitPrice: photo.defaultPrice,
            quantity: 1,
            totalPrice: 15000,
          ),
        ],
      ),
      assignNewNumber: true,
    );

    // Update photography price to 18,000
    await serviceRepo.upsertService(
      photo.copyWith(defaultPrice: 18000.0, updatedAt: now),
    );

    final updatedPhoto = (await serviceRepo.getServices())
        .firstWhere((s) => s.id == 'srv_photo');
    expect(updatedPhoto.defaultPrice, 18000.0);

    // Historical invoice must retain 15,000
    final loadedInv1 = await invoiceRepo.getInvoiceById(inv1.id);
    expect(loadedInv1, isNotNull);
    expect(loadedInv1!.items.first.unitPrice, 15000.0);
    expect(loadedInv1.grandTotal, 15000.0);
  });

  test('TEST 2: Customising a saved package for a customer leaves original unchanged',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final pkg = await packageRepo.getPackageById('pkg_premium_wedding');
    expect(pkg, isNotNull);
    expect(pkg!.items.length, 5);
    expect(pkg.effectivePrice, 70000.0);

    final wizardNotifier = container.read(invoiceWizardProvider.notifier);
    wizardNotifier.addPackage(pkg);

    var state = container.read(invoiceWizardProvider);
    expect(state.packageGroups.length, 1);
    final group = state.packageGroups.first;

    // Remove Videography (pki_2 / srv_video)
    final videoItem =
        group.items.firstWhere((i) => i.serviceId == 'srv_video');
    wizardNotifier.removePackageItem(group.groupId, videoItem.id);

    // Add additional Lighting
    wizardNotifier.addItemToPackageGroup(
      group.groupId,
      const DraftLineItem(
        id: 'extra_light',
        serviceId: 'srv_lighting',
        serviceName: 'Additional Stage Lighting',
        description: 'Extra trusses',
        unitType: 'per day',
        unitPrice: 5000,
        quantity: 1,
      ),
    );

    state = container.read(invoiceWizardProvider);
    final modifiedGroup = state.packageGroups.first;
    expect(modifiedGroup.isCustomised, isTrue);
    // 78000 - 20000 + 5000 = 63000
    expect(modifiedGroup.effectiveTotal, 63000.0);

    // Verify original saved package is untouched
    final reloadedPkg = await packageRepo.getPackageById('pkg_premium_wedding');
    expect(reloadedPkg!.items.length, 5);
    expect(reloadedPkg.effectivePrice, 70000.0);
  });

  test('TEST 3: Changing saved package contents preserves previously generated invoices',
      () async {
    final pkg = await packageRepo.getPackageById('pkg_premium_wedding');
    expect(pkg, isNotNull);

    final now = DateTime.now().toIso8601String();
    final inv = await invoiceRepo.saveInvoice(
      Invoice(
        id: 'inv_t3',
        invoiceNumber: '',
        invoiceDate: now,
        status: 'generated',
        customerName: 'Meera',
        customerPhone: '8888888888',
        eventName: 'Meera Reception',
        eventType: 'Reception',
        eventDate: now,
        eventVenue: 'Convention Center',
        subtotal: 70000,
        discountType: 'fixed',
        discountValue: 0,
        discountAmount: 0,
        grandTotal: 70000,
        createdAt: now,
        updatedAt: now,
        items: pkg!.items
            .map(
              (i) => InvoiceItem(
                id: 'ivi_${i.id}',
                invoiceId: 'inv_t3',
                serviceId: i.serviceId,
                packageId: pkg.id,
                packageGroupId: 'grp_1',
                packageName: pkg.name,
                serviceName: i.serviceName,
                description: i.description,
                unitType: i.unitType,
                unitPrice: i.unitPrice,
                quantity: i.quantity,
                totalPrice: i.totalPrice,
              ),
            )
            .toList(),
      ),
      assignNewNumber: true,
    );

    // Modify saved package: remove 2 items and change custom price
    await packageRepo.savePackage(
      pkg.copyWith(
        customPrice: 45000.0,
        items: pkg.items.take(3).toList(),
      ),
    );

    final loadedInv = await invoiceRepo.getInvoiceById(inv.id);
    expect(loadedInv!.items.length, 5);
    expect(loadedInv.grandTotal, 70000.0);
  });

  test('TEST 4: Combine package + individual services + percentage discount (no GST)',
      () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final pkg = (await packageRepo.getPackageById('pkg_premium_wedding'))!;
    final floral = (await serviceRepo.getServices())
        .firstWhere((s) => s.id == 'srv_floral');

    final notifier = container.read(invoiceWizardProvider.notifier);
    notifier.updateCustomerFields(name: 'Rohan', phone: '9876543210');
    notifier.updateEventDetails(eventName: 'Rohan Sangeet', eventType: 'Wedding');
    notifier.addPackage(pkg); // 70,000
    notifier.addServiceItem(floral); // 18,000
    notifier.updateBillingSummary(discountType: 'percentage', discountValue: 10);

    final state = container.read(invoiceWizardProvider);
    expect(state.subtotal, 88000.0);
    expect(state.discountAmount, 8800.0);
    expect(state.grandTotal, 79200.0);

    final saved = await notifier.persistInvoice(status: 'generated');
    expect(saved.grandTotal, 79200.0);
    expect(saved.invoiceNumber, 'INV-1001');
  });

  test('TEST 5 & 6: Persistence, Export & Restore database backup', () async {
    final now = DateTime.now().toIso8601String();
    await customerRepo.upsertCustomer(
      Customer(
        id: 'cust_backup_1',
        name: 'Vikram Singh',
        phone: '9123456789',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await serviceRepo.upsertService(
      ServiceItem(
        id: 'srv_drone',
        name: 'Drone Cinematography',
        description: 'Aerial 4K coverage',
        category: 'Media & Production',
        defaultPrice: 12000,
        unitType: 'per event',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final backupJson = await dbHelper.exportBackupJson();
    expect(backupJson.contains('Vikram Singh'), isTrue);
    expect(backupJson.contains('Drone Cinematography'), isTrue);

    // Clear all data
    await dbHelper.clearAllData();
    final customersAfterClear = await customerRepo.getCustomers();
    expect(customersAfterClear, isEmpty);

    // Restore from backup
    await dbHelper.restoreBackupJson(backupJson);
    final restoredCustomers = await customerRepo.getCustomers();
    expect(restoredCustomers.length, 1);
    expect(restoredCustomers.first.name, 'Vikram Singh');

    final restoredServices = await serviceRepo.getServices();
    expect(restoredServices.any((s) => s.id == 'srv_drone'), isTrue);
  });

  test('PDF Generation: produces valid A4 PDF bytes without GST', () async {
    final profile = await businessRepo.getProfile();
    final now = DateTime.now().toIso8601String();
    final invoice = Invoice(
      id: 'inv_pdf',
      invoiceNumber: 'INV-1001',
      invoiceDate: now,
      status: 'generated',
      customerName: 'Ananya Sharma',
      customerPhone: '+91 98000 11223',
      eventName: 'Ananya Wedding',
      eventType: 'Wedding',
      eventDate: now,
      eventVenue: 'Leela Palace',
      subtotal: 70000,
      discountType: 'fixed',
      discountValue: 5000,
      discountAmount: 5000,
      grandTotal: 65000,
      createdAt: now,
      updatedAt: now,
      items: const [
        InvoiceItem(
          id: 'i1',
          invoiceId: 'inv_pdf',
          serviceName: 'Photography',
          description: 'Full day coverage',
          unitType: 'per event',
          unitPrice: 15000,
          quantity: 1,
          totalPrice: 15000,
        ),
      ],
    );

    final bytes = await InvoicePdfService.buildInvoicePdf(
      invoice: invoice,
      profile: profile,
    );
    expect(bytes.length, greaterThan(500));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
