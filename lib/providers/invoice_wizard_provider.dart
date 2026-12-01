import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/customer.dart';
import '../data/models/event_package.dart';
import '../data/models/invoice.dart';
import '../data/models/invoice_item.dart';
import '../data/models/package_item.dart';
import '../data/models/service_item.dart';
import 'branding_provider.dart';
import 'invoice_provider.dart';
import 'package_provider.dart';

class DraftLineItem {
  const DraftLineItem({
    required this.id,
    this.serviceId,
    required this.serviceName,
    required this.description,
    required this.unitType,
    required this.unitPrice,
    required this.quantity,
  });

  final String id;
  final String? serviceId;
  final String serviceName;
  final String description;
  final String unitType;
  final double unitPrice;
  final double quantity;

  double get totalPrice => unitPrice * quantity;

  DraftLineItem copyWith({
    String? id,
    String? serviceId,
    String? serviceName,
    String? description,
    String? unitType,
    double? unitPrice,
    double? quantity,
  }) {
    return DraftLineItem(
      id: id ?? this.id,
      serviceId: serviceId ?? this.serviceId,
      serviceName: serviceName ?? this.serviceName,
      description: description ?? this.description,
      unitType: unitType ?? this.unitType,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
    );
  }
}

/// Temporary invoice-specific copy of a saved EventPackage.
/// Modifying this NEVER alters the saved package in the catalogue.
class DraftPackageGroup {
  const DraftPackageGroup({
    required this.groupId,
    this.originalPackageId,
    required this.packageName,
    required this.category,
    this.originalCustomPrice,
    this.customPackagePrice,
    this.isCustomised = false,
    required this.items,
  });

  final String groupId;
  final String? originalPackageId;
  final String packageName;
  final String category;
  final double? originalCustomPrice;
  final double? customPackagePrice;
  final bool isCustomised;
  final List<DraftLineItem> items;

  double get itemsSum =>
      items.fold<double>(0.0, (sum, item) => sum + item.totalPrice);

  double get effectiveTotal {
    if (!isCustomised && originalCustomPrice != null) {
      return originalCustomPrice!;
    }
    return customPackagePrice ?? itemsSum;
  }

  double get bundleAdjustment => effectiveTotal - itemsSum;

  DraftPackageGroup copyWith({
    String? groupId,
    String? originalPackageId,
    String? packageName,
    String? category,
    double? originalCustomPrice,
    double? customPackagePrice,
    bool clearCustomPackagePrice = false,
    bool? isCustomised,
    List<DraftLineItem>? items,
  }) {
    return DraftPackageGroup(
      groupId: groupId ?? this.groupId,
      originalPackageId: originalPackageId ?? this.originalPackageId,
      packageName: packageName ?? this.packageName,
      category: category ?? this.category,
      originalCustomPrice: originalCustomPrice ?? this.originalCustomPrice,
      customPackagePrice: clearCustomPackagePrice
          ? null
          : (customPackagePrice ?? this.customPackagePrice),
      isCustomised: isCustomised ?? this.isCustomised,
      items: items ?? this.items,
    );
  }
}

class InvoiceWizardState {
  const InvoiceWizardState({
    this.editingInvoiceId,
    this.existingInvoiceNumber,
    this.existingStatus = 'draft',
    this.existingCreatedAt,
    this.customerId,
    this.customerName = '',
    this.customerPhone = '',
    this.customerEmail = '',
    this.customerAddress = '',
    this.eventName = '',
    this.eventType = 'Wedding',
    this.eventDate = '',
    this.eventVenue = '',
    this.eventNotes = '',
    this.individualItems = const [],
    this.packageGroups = const [],
    this.discountType = 'fixed',
    this.discountValue = 0,
    this.notes = '',
    this.terms = '',
    this.footer = '',
  });

  final String? editingInvoiceId;
  final String? existingInvoiceNumber;
  final String existingStatus;
  final String? existingCreatedAt;

  // Step 1
  final String? customerId;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String customerAddress;

  // Step 2
  final String eventName;
  final String eventType;
  final String eventDate;
  final String eventVenue;
  final String eventNotes;

  // Step 3
  final List<DraftLineItem> individualItems;
  final List<DraftPackageGroup> packageGroups;

  // Step 4
  final String discountType; // 'fixed' or 'percentage'
  final double discountValue;
  final String notes;
  final String terms;
  final String footer;

  double get individualSubtotal =>
      individualItems.fold<double>(0.0, (sum, i) => sum + i.totalPrice);

  double get packagesSubtotal =>
      packageGroups.fold<double>(0.0, (sum, g) => sum + g.effectiveTotal);

  double get subtotal => individualSubtotal + packagesSubtotal;

  double get discountAmount {
    if (discountValue <= 0 || subtotal <= 0) return 0.0;
    if (discountType == 'percentage') {
      final raw = subtotal * (discountValue.clamp(0, 100) / 100.0);
      return raw > subtotal ? subtotal : raw;
    }
    return discountValue > subtotal ? subtotal : discountValue;
  }

  double get grandTotal {
    final total = subtotal - discountAmount;
    return total < 0 ? 0.0 : total;
  }

  bool get hasItems =>
      individualItems.isNotEmpty ||
      packageGroups.any((g) => g.items.isNotEmpty);

  InvoiceWizardState copyWith({
    String? editingInvoiceId,
    String? existingInvoiceNumber,
    String? existingStatus,
    String? existingCreatedAt,
    String? customerId,
    bool clearCustomerId = false,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? customerAddress,
    String? eventName,
    String? eventType,
    String? eventDate,
    String? eventVenue,
    String? eventNotes,
    List<DraftLineItem>? individualItems,
    List<DraftPackageGroup>? packageGroups,
    String? discountType,
    double? discountValue,
    String? notes,
    String? terms,
    String? footer,
  }) {
    return InvoiceWizardState(
      editingInvoiceId: editingInvoiceId ?? this.editingInvoiceId,
      existingInvoiceNumber:
          existingInvoiceNumber ?? this.existingInvoiceNumber,
      existingStatus: existingStatus ?? this.existingStatus,
      existingCreatedAt: existingCreatedAt ?? this.existingCreatedAt,
      customerId: clearCustomerId ? null : (customerId ?? this.customerId),
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      customerAddress: customerAddress ?? this.customerAddress,
      eventName: eventName ?? this.eventName,
      eventType: eventType ?? this.eventType,
      eventDate: eventDate ?? this.eventDate,
      eventVenue: eventVenue ?? this.eventVenue,
      eventNotes: eventNotes ?? this.eventNotes,
      individualItems: individualItems ?? this.individualItems,
      packageGroups: packageGroups ?? this.packageGroups,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      notes: notes ?? this.notes,
      terms: terms ?? this.terms,
      footer: footer ?? this.footer,
    );
  }
}

class InvoiceWizardNotifier extends Notifier<InvoiceWizardState> {
  static const _uuid = Uuid();

  @override
  InvoiceWizardState build() {
    final branding = ref.read(brandingProvider).valueOrNull;
    return InvoiceWizardState(
      eventDate: DateTime.now().toIso8601String(),
      discountType: branding?.profile.defaultDiscountType ?? 'fixed',
      discountValue: branding?.profile.defaultDiscountValue ?? 0,
      terms: branding?.profile.defaultTerms ?? '',
      footer: branding?.profile.invoiceFooter ?? '',
    );
  }

  void resetNew() {
    final branding = ref.read(brandingProvider).valueOrNull;
    state = InvoiceWizardState(
      eventDate: DateTime.now().toIso8601String(),
      discountType: branding?.profile.defaultDiscountType ?? 'fixed',
      discountValue: branding?.profile.defaultDiscountValue ?? 0,
      terms: branding?.profile.defaultTerms ?? '',
      footer: branding?.profile.invoiceFooter ?? '',
    );
  }

  void loadFromInvoice(Invoice invoice) {
    final individuals = <DraftLineItem>[];
    final grouped = <String, List<InvoiceItem>>{};

    for (final item in invoice.items) {
      if (item.packageGroupId != null && item.packageGroupId!.isNotEmpty) {
        grouped.putIfAbsent(item.packageGroupId!, () => []).add(item);
      } else {
        individuals.add(
          DraftLineItem(
            id: item.id,
            serviceId: item.serviceId,
            serviceName: item.serviceName,
            description: item.description,
            unitType: item.unitType,
            unitPrice: item.unitPrice,
            quantity: item.quantity,
          ),
        );
      }
    }

    final pkgGroups = <DraftPackageGroup>[];
    for (final entry in grouped.entries) {
      final rawItems = entry.value;
      final normalItems =
          rawItems.where((i) => !i.isPackageDiscountLine).toList();
      final discountLine =
          rawItems.where((i) => i.isPackageDiscountLine).firstOrNull;
      final first = rawItems.first;
      final itemsSum =
          normalItems.fold<double>(0.0, (s, i) => s + i.totalPrice);
      final customTotal =
          discountLine != null ? itemsSum + discountLine.totalPrice : null;

      pkgGroups.add(
        DraftPackageGroup(
          groupId: entry.key,
          originalPackageId: first.packageId,
          packageName: first.packageName ?? 'Event Package',
          category: 'Event',
          originalCustomPrice: customTotal,
          customPackagePrice: customTotal,
          isCustomised: first.isPackageCustomised,
          items: normalItems
              .map(
                (i) => DraftLineItem(
                  id: i.id,
                  serviceId: i.serviceId,
                  serviceName: i.serviceName,
                  description: i.description,
                  unitType: i.unitType,
                  unitPrice: i.unitPrice,
                  quantity: i.quantity,
                ),
              )
              .toList(),
        ),
      );
    }

    state = InvoiceWizardState(
      editingInvoiceId: invoice.id,
      existingInvoiceNumber: invoice.invoiceNumber,
      existingStatus: invoice.status,
      existingCreatedAt: invoice.createdAt,
      customerId: invoice.customerId,
      customerName: invoice.customerName,
      customerPhone: invoice.customerPhone,
      customerEmail: invoice.customerEmail,
      customerAddress: invoice.customerAddress,
      eventName: invoice.eventName,
      eventType: invoice.eventType,
      eventDate: invoice.eventDate,
      eventVenue: invoice.eventVenue,
      eventNotes: invoice.eventNotes,
      individualItems: individuals,
      packageGroups: pkgGroups,
      discountType: invoice.discountType,
      discountValue: invoice.discountValue,
      notes: invoice.notes,
      terms: invoice.terms,
      footer: invoice.footer,
    );
  }

  void selectCustomer(Customer customer) {
    state = state.copyWith(
      customerId: customer.id,
      customerName: customer.name,
      customerPhone: customer.phone,
      customerEmail: customer.email,
      customerAddress: customer.address,
    );
  }

  void updateCustomerFields({
    String? name,
    String? phone,
    String? email,
    String? address,
  }) {
    state = state.copyWith(
      customerName: name,
      customerPhone: phone,
      customerEmail: email,
      customerAddress: address,
    );
  }

  void updateEventDetails({
    String? eventName,
    String? eventType,
    String? eventDate,
    String? eventVenue,
    String? eventNotes,
  }) {
    state = state.copyWith(
      eventName: eventName,
      eventType: eventType,
      eventDate: eventDate,
      eventVenue: eventVenue,
      eventNotes: eventNotes,
    );
  }

  void addServiceItem(ServiceItem service) {
    final item = DraftLineItem(
      id: 'dli_${_uuid.v4()}',
      serviceId: service.id,
      serviceName: service.name,
      description: service.description,
      unitType: service.unitType,
      unitPrice: service.defaultPrice,
      quantity: 1,
    );
    state = state.copyWith(
      individualItems: [...state.individualItems, item],
    );
  }

  void addCustomLineItem({
    required String name,
    required String description,
    required String unitType,
    required double unitPrice,
    required double quantity,
  }) {
    final item = DraftLineItem(
      id: 'dli_${_uuid.v4()}',
      serviceId: null,
      serviceName: name.trim(),
      description: description.trim(),
      unitType: unitType.trim(),
      unitPrice: unitPrice,
      quantity: quantity,
    );
    state = state.copyWith(
      individualItems: [...state.individualItems, item],
    );
  }

  void updateIndividualItem(String itemId, {double? unitPrice, double? quantity}) {
    final updated = state.individualItems.map((item) {
      if (item.id != itemId) return item;
      return item.copyWith(unitPrice: unitPrice, quantity: quantity);
    }).toList();
    state = state.copyWith(individualItems: updated);
  }

  void removeIndividualItem(String itemId) {
    state = state.copyWith(
      individualItems:
          state.individualItems.where((i) => i.id != itemId).toList(),
    );
  }

  /// Creates a temporary invoice-specific copy of [pkg] so any customization
  /// never affects the saved catalogue package.
  void addPackage(EventPackage pkg) {
    final groupId = 'pkgrp_${_uuid.v4()}';
    final copiedItems = pkg.items
        .map(
          (i) => DraftLineItem(
            id: 'dli_${_uuid.v4()}',
            serviceId: i.serviceId,
            serviceName: i.serviceName,
            description: i.description,
            unitType: i.unitType,
            unitPrice: i.unitPrice,
            quantity: i.quantity,
          ),
        )
        .toList();

    final group = DraftPackageGroup(
      groupId: groupId,
      originalPackageId: pkg.id,
      packageName: pkg.name,
      category: pkg.category,
      originalCustomPrice: pkg.customPrice,
      customPackagePrice: pkg.customPrice,
      isCustomised: false,
      items: copiedItems,
    );

    state = state.copyWith(
      packageGroups: [...state.packageGroups, group],
    );
  }

  void removePackageGroup(String groupId) {
    state = state.copyWith(
      packageGroups:
          state.packageGroups.where((g) => g.groupId != groupId).toList(),
    );
  }

  void updatePackageItem(
    String groupId,
    String itemId, {
    double? unitPrice,
    double? quantity,
  }) {
    final updatedGroups = state.packageGroups.map((g) {
      if (g.groupId != groupId) return g;
      final updatedItems = g.items.map((item) {
        if (item.id != itemId) return item;
        return item.copyWith(unitPrice: unitPrice, quantity: quantity);
      }).toList();
      return g.copyWith(
        isCustomised: true,
        clearCustomPackagePrice: true,
        items: updatedItems,
      );
    }).toList();
    state = state.copyWith(packageGroups: updatedGroups);
  }

  void removePackageItem(String groupId, String itemId) {
    final updatedGroups = state.packageGroups.map((g) {
      if (g.groupId != groupId) return g;
      final remaining = g.items.where((i) => i.id != itemId).toList();
      return g.copyWith(
        isCustomised: true,
        clearCustomPackagePrice: true,
        items: remaining,
      );
    }).toList();
    state = state.copyWith(packageGroups: updatedGroups);
  }

  void addItemToPackageGroup(String groupId, DraftLineItem newItem) {
    final updatedGroups = state.packageGroups.map((g) {
      if (g.groupId != groupId) return g;
      return g.copyWith(
        isCustomised: true,
        clearCustomPackagePrice: true,
        items: [...g.items, newItem],
      );
    }).toList();
    state = state.copyWith(packageGroups: updatedGroups);
  }

  void setPackageCustomTotal(String groupId, double? customTotal) {
    final updatedGroups = state.packageGroups.map((g) {
      if (g.groupId != groupId) return g;
      return g.copyWith(
        isCustomised: true,
        customPackagePrice: customTotal,
        clearCustomPackagePrice: customTotal == null,
      );
    }).toList();
    state = state.copyWith(packageGroups: updatedGroups);
  }

  Future<EventPackage> saveCustomisedPackageAsNew(
    DraftPackageGroup group,
    String newPackageName,
  ) async {
    final items = group.items
        .asMap()
        .entries
        .map(
          (e) => PackageItem(
            id: '',
            packageId: '',
            serviceId: e.value.serviceId,
            serviceName: e.value.serviceName,
            description: e.value.description,
            unitType: e.value.unitType,
            unitPrice: e.value.unitPrice,
            quantity: e.value.quantity,
            isCustom: e.value.serviceId == null,
            sortOrder: e.key,
          ),
        )
        .toList();

    return ref.read(packageListProvider.notifier).savePackage(
          name: newPackageName,
          description: 'Customised from ${group.packageName}',
          category: group.category,
          customPrice: group.customPackagePrice,
          items: items,
        );
  }

  void updateBillingSummary({
    String? discountType,
    double? discountValue,
    String? notes,
    String? terms,
    String? footer,
  }) {
    state = state.copyWith(
      discountType: discountType,
      discountValue: discountValue,
      notes: notes,
      terms: terms,
      footer: footer,
    );
  }

  Future<Invoice> persistInvoice({required String status}) async {
    final now = DateTime.now().toIso8601String();
    final isNew = state.editingInvoiceId == null;
    final invoiceId = state.editingInvoiceId ?? 'inv_${_uuid.v4()}';

    final items = <InvoiceItem>[];
    var sortIndex = 0;

    for (final group in state.packageGroups) {
      final pkgDisplayName = group.isCustomised
          ? '${group.packageName} (Customised)'
          : group.packageName;

      for (final item in group.items) {
        items.add(
          InvoiceItem(
            id: 'ivi_${_uuid.v4()}',
            invoiceId: invoiceId,
            serviceId: item.serviceId,
            packageId: group.originalPackageId,
            packageGroupId: group.groupId,
            packageName: pkgDisplayName,
            isPackageCustomised: group.isCustomised,
            isPackageDiscountLine: false,
            serviceName: item.serviceName,
            description: item.description,
            unitType: item.unitType,
            unitPrice: item.unitPrice,
            quantity: item.quantity,
            totalPrice: item.totalPrice,
            sortOrder: sortIndex++,
          ),
        );
      }

      if (group.bundleAdjustment.abs() > 0.01) {
        final adj = group.bundleAdjustment;
        items.add(
          InvoiceItem(
            id: 'ivi_${_uuid.v4()}',
            invoiceId: invoiceId,
            serviceId: null,
            packageId: group.originalPackageId,
            packageGroupId: group.groupId,
            packageName: pkgDisplayName,
            isPackageCustomised: group.isCustomised,
            isPackageDiscountLine: true,
            serviceName: adj < 0
                ? 'Package Bundle Savings ($pkgDisplayName)'
                : 'Package Price Adjustment ($pkgDisplayName)',
            description: 'Custom package pricing adjustment',
            unitType: 'package',
            unitPrice: adj,
            quantity: 1,
            totalPrice: adj,
            sortOrder: sortIndex++,
          ),
        );
      }
    }

    for (final item in state.individualItems) {
      items.add(
        InvoiceItem(
          id: 'ivi_${_uuid.v4()}',
          invoiceId: invoiceId,
          serviceId: item.serviceId,
          packageId: null,
          packageGroupId: null,
          packageName: null,
          isPackageCustomised: false,
          isPackageDiscountLine: false,
          serviceName: item.serviceName,
          description: item.description,
          unitType: item.unitType,
          unitPrice: item.unitPrice,
          quantity: item.quantity,
          totalPrice: item.totalPrice,
          sortOrder: sortIndex++,
        ),
      );
    }

    final invoice = Invoice(
      id: invoiceId,
      invoiceNumber: state.existingInvoiceNumber ?? '',
      invoiceDate: now,
      status: status,
      customerId: state.customerId,
      customerName: state.customerName.trim(),
      customerPhone: state.customerPhone.trim(),
      customerEmail: state.customerEmail.trim(),
      customerAddress: state.customerAddress.trim(),
      eventName: state.eventName.trim(),
      eventType: state.eventType.trim(),
      eventDate: state.eventDate,
      eventVenue: state.eventVenue.trim(),
      eventNotes: state.eventNotes.trim(),
      subtotal: state.subtotal,
      discountType: state.discountType,
      discountValue: state.discountValue,
      discountAmount: state.discountAmount,
      grandTotal: state.grandTotal,
      notes: state.notes.trim(),
      terms: state.terms.trim(),
      footer: state.footer.trim(),
      createdAt: state.existingCreatedAt ?? now,
      updatedAt: now,
      items: items,
    );

    final saved = await ref.read(invoiceListProvider.notifier).saveInvoice(
          invoice,
          assignNewNumber: isNew || (state.existingInvoiceNumber?.isEmpty ?? true),
        );

    state = state.copyWith(
      editingInvoiceId: saved.id,
      existingInvoiceNumber: saved.invoiceNumber,
      existingStatus: saved.status,
      existingCreatedAt: saved.createdAt,
    );

    return saved;
  }
}

final invoiceWizardProvider =
    NotifierProvider<InvoiceWizardNotifier, InvoiceWizardState>(
  InvoiceWizardNotifier.new,
);
