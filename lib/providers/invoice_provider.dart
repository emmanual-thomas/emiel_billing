import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/invoice.dart';
import '../data/models/invoice_item.dart';
import 'branding_provider.dart';
import 'database_provider.dart';

class DashboardStats {
  const DashboardStats({
    required this.totalInvoices,
    required this.generatedCount,
    required this.draftCount,
    required this.cancelledCount,
    required this.totalInvoicedAmount,
    required this.totalOutstandingAmount,
    required this.recentInvoices,
  });

  final int totalInvoices;
  final int generatedCount;
  final int draftCount;
  final int cancelledCount;
  final double totalInvoicedAmount;
  final double totalOutstandingAmount;
  final List<Invoice> recentInvoices;
}

class InvoiceNotifier extends AsyncNotifier<List<Invoice>> {
  static const _uuid = Uuid();

  @override
  Future<List<Invoice>> build() async {
    return ref.watch(invoiceRepositoryProvider).getInvoices();
  }

  Future<Invoice> saveInvoice(
    Invoice invoice, {
    required bool assignNewNumber,
  }) async {
    final saved = await ref
        .read(invoiceRepositoryProvider)
        .saveInvoice(invoice, assignNewNumber: assignNewNumber);
    ref.invalidateSelf();
    ref.invalidate(brandingProvider);
    return saved;
  }

  Future<void> updateStatus(String id, String status) async {
    await ref.read(invoiceRepositoryProvider).updateStatus(id, status);
    ref.invalidateSelf();
  }

  Future<void> updatePdfPath(String id, String pdfPath) async {
    await ref.read(invoiceRepositoryProvider).updatePdfPath(id, pdfPath);
    ref.invalidateSelf();
  }

  Future<Invoice> duplicateInvoice(Invoice source) async {
    final now = DateTime.now().toIso8601String();
    final newId = 'inv_${_uuid.v4()}';
    final copiedItems = source.items
        .asMap()
        .entries
        .map(
          (e) => InvoiceItem(
            id: 'ivi_${_uuid.v4()}',
            invoiceId: newId,
            serviceId: e.value.serviceId,
            packageId: e.value.packageId,
            packageGroupId: e.value.packageGroupId,
            packageName: e.value.packageName,
            isPackageCustomised: e.value.isPackageCustomised,
            isPackageDiscountLine: e.value.isPackageDiscountLine,
            serviceName: e.value.serviceName,
            description: e.value.description,
            unitType: e.value.unitType,
            unitPrice: e.value.unitPrice,
            quantity: e.value.quantity,
            totalPrice: e.value.totalPrice,
            sortOrder: e.key,
          ),
        )
        .toList();

    final copy = source.copyWith(
      id: newId,
      invoiceNumber: '',
      invoiceDate: DateTime.now().toIso8601String(),
      status: 'draft',
      pdfPath: null,
      createdAt: now,
      updatedAt: now,
      items: copiedItems,
    );

    final saved = await saveInvoice(copy, assignNewNumber: true);
    return saved;
  }

  Future<void> deleteInvoice(String id) async {
    await ref.read(invoiceRepositoryProvider).deleteInvoice(id);
    ref.invalidateSelf();
  }
}

final invoiceListProvider =
    AsyncNotifierProvider<InvoiceNotifier, List<Invoice>>(
  InvoiceNotifier.new,
);

final dashboardStatsProvider = Provider<DashboardStats>((ref) {
  final invoices = ref.watch(invoiceListProvider).valueOrNull ?? const [];
  final generated =
      invoices.where((i) => i.status == 'generated').toList();
  final drafts = invoices.where((i) => i.status == 'draft').toList();
  final cancelled =
      invoices.where((i) => i.status == 'cancelled').toList();

  final totalInvoiced =
      generated.fold<double>(0.0, (sum, i) => sum + i.grandTotal);
  final totalOutstanding =
      drafts.fold<double>(0.0, (sum, i) => sum + i.grandTotal);

  return DashboardStats(
    totalInvoices: generated.length,
    generatedCount: generated.length,
    draftCount: drafts.length,
    cancelledCount: cancelled.length,
    totalInvoicedAmount: totalInvoiced,
    totalOutstandingAmount: totalOutstanding,
    recentInvoices: invoices.take(5).toList(),
  );
});
