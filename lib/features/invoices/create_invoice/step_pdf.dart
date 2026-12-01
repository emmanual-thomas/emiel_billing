import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/invoice.dart';
import '../../../data/models/invoice_item.dart';
import '../../../providers/branding_provider.dart';
import '../../../providers/invoice_provider.dart';
import '../../../providers/invoice_wizard_provider.dart';
import '../../pdf/invoice_pdf_service.dart';

class StepPdf extends ConsumerStatefulWidget {
  const StepPdf({super.key});

  @override
  ConsumerState<StepPdf> createState() => _StepPdfState();
}

class _StepPdfState extends ConsumerState<StepPdf> {
  bool _isBusy = false;

  Future<Uint8List> _buildPreviewBytes() async {
    final w = ref.read(invoiceWizardProvider);
    final branding =
        ref.read(brandingProvider).valueOrNull ?? defaultBrandingFallback;

    final items = <InvoiceItem>[];
    // Re-use wizard's items snapshot for live preview
    final now = DateTime.now().toIso8601String();
    final previewInvoice = Invoice(
      id: w.editingInvoiceId ?? 'preview',
      invoiceNumber: w.existingInvoiceNumber ?? branding.numberConfig.previewNext,
      invoiceDate: now,
      status: w.existingStatus,
      customerId: w.customerId,
      customerName: w.customerName,
      customerPhone: w.customerPhone,
      customerEmail: w.customerEmail,
      customerAddress: w.customerAddress,
      eventName: w.eventName,
      eventType: w.eventType,
      eventDate: w.eventDate,
      eventVenue: w.eventVenue,
      eventNotes: w.eventNotes,
      subtotal: w.subtotal,
      discountType: w.discountType,
      discountValue: w.discountValue,
      discountAmount: w.discountAmount,
      grandTotal: w.grandTotal,
      notes: w.notes,
      terms: w.terms,
      footer: w.footer,
      createdAt: now,
      updatedAt: now,
      items: items,
    );

    // Populate items using wizard groups + individual items
    final builtItems = <InvoiceItem>[];
    for (final group in w.packageGroups) {
      final pkgName = group.isCustomised
          ? '${group.packageName} (Customised)'
          : group.packageName;
      for (final item in group.items) {
        builtItems.add(
          InvoiceItem(
            id: item.id,
            invoiceId: previewInvoice.id,
            packageName: pkgName,
            serviceName: item.serviceName,
            description: item.description,
            unitType: item.unitType,
            unitPrice: item.unitPrice,
            quantity: item.quantity,
            totalPrice: item.totalPrice,
          ),
        );
      }
      if (group.bundleAdjustment.abs() > 0.01) {
        builtItems.add(
          InvoiceItem(
            id: 'adj_${group.groupId}',
            invoiceId: previewInvoice.id,
            isPackageDiscountLine: true,
            serviceName: group.bundleAdjustment < 0
                ? 'Package Bundle Savings ($pkgName)'
                : 'Package Price Adjustment ($pkgName)',
            description: 'Custom package pricing adjustment',
            unitType: 'package',
            unitPrice: group.bundleAdjustment,
            quantity: 1,
            totalPrice: group.bundleAdjustment,
          ),
        );
      }
    }
    for (final item in w.individualItems) {
      builtItems.add(
        InvoiceItem(
          id: item.id,
          invoiceId: previewInvoice.id,
          serviceName: item.serviceName,
          description: item.description,
          unitType: item.unitType,
          unitPrice: item.unitPrice,
          quantity: item.quantity,
          totalPrice: item.totalPrice,
        ),
      );
    }

    return InvoicePdfService.buildInvoicePdf(
      invoice: previewInvoice.copyWith(items: builtItems),
      profile: branding.profile,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wizard = ref.watch(invoiceWizardProvider);
    final theme = Theme.of(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: ${CurrencyFormatter.format(wizard.grandTotal)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${wizard.customerName} • ${wizard.eventName}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        Expanded(
          child: PdfPreview(
            build: (_) => _buildPreviewBytes(),
            allowPrinting: true,
            allowSharing: true,
            canChangeOrientation: false,
            canChangePageFormat: false,
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isBusy ? null : () => _save(status: 'draft'),
                    child: const Text('Save Draft'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed:
                        _isBusy ? null : () => _save(status: 'generated'),
                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                    label: Text(_isBusy ? 'Generating...' : 'Generate & Share'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _save({required String status}) async {
    setState(() => _isBusy = true);
    try {
      final saved = await ref
          .read(invoiceWizardProvider.notifier)
          .persistInvoice(status: status);

      final branding =
          ref.read(brandingProvider).valueOrNull ?? defaultBrandingFallback;
      final bytes = await InvoicePdfService.buildInvoicePdf(
        invoice: saved,
        profile: branding.profile,
      );
      final file = await InvoicePdfService.savePdfFile(
        invoice: saved,
        bytes: bytes,
      );
      await ref
          .read(invoiceListProvider.notifier)
          .updatePdfPath(saved.id, file.path);

      if (status == 'generated') {
        await Share.shareXFiles(
          [XFile(file.path)],
          subject: '${saved.invoiceNumber} - ${saved.eventName}',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'draft'
                  ? 'Saved draft ${saved.invoiceNumber}'
                  : 'Generated ${saved.invoiceNumber}',
            ),
          ),
        );
        Navigator.of(context).pop(saved);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }
}
