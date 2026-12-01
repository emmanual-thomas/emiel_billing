import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/invoice.dart';
import '../../providers/branding_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/invoice_wizard_provider.dart';
import '../pdf/invoice_pdf_service.dart';
import 'create_invoice/create_invoice_screen.dart';

class InvoiceDetailScreen extends ConsumerWidget {
  const InvoiceDetailScreen({super.key, required this.invoiceId});

  final String invoiceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoices = ref.watch(invoiceListProvider).valueOrNull ?? const [];
    final invoice = invoices.where((i) => i.id == invoiceId).firstOrNull;
    final theme = Theme.of(context);

    if (invoice == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Invoice')),
        body: const Center(child: Text('Invoice not found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(invoice.invoiceNumber),
        actions: [
          PopupMenuButton<String>(
            onSelected: (action) => _handleAction(context, ref, invoice, action),
            itemBuilder: (_) => [
              if (invoice.status == 'draft')
                const PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Edit Draft'),
                  ),
                ),
              const PopupMenuItem(
                value: 'duplicate',
                child: ListTile(
                  leading: Icon(Icons.copy_rounded),
                  title: Text('Duplicate Invoice'),
                ),
              ),
              const PopupMenuItem(
                value: 'regenerate',
                child: ListTile(
                  leading: Icon(Icons.refresh_rounded),
                  title: Text('Regenerate PDF'),
                ),
              ),
              if (invoice.status != 'cancelled')
                const PopupMenuItem(
                  value: 'cancel',
                  child: ListTile(
                    leading: Icon(
                      Icons.cancel_outlined,
                      color: AppTheme.statusError,
                    ),
                    title: Text(
                      'Cancel Invoice',
                      style: TextStyle(color: AppTheme.statusError),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      invoice.invoiceNumber,
                      style: theme.textTheme.headlineMedium,
                    ),
                    StatusBadge.invoiceStatus(invoice.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Issued ${DateFormatter.formatIso(invoice.invoiceDate)}',
                  style: theme.textTheme.bodyMedium,
                ),
                const Divider(height: 22),
                Text('Customer', style: theme.textTheme.labelSmall),
                const SizedBox(height: 4),
                Text(invoice.customerName, style: theme.textTheme.titleMedium),
                if (invoice.customerPhone.isNotEmpty)
                  Text(invoice.customerPhone, style: theme.textTheme.bodyMedium),
                if (invoice.customerEmail.isNotEmpty)
                  Text(invoice.customerEmail, style: theme.textTheme.bodyMedium),
                if (invoice.customerAddress.isNotEmpty)
                  Text(
                    invoice.customerAddress,
                    style: theme.textTheme.bodyMedium,
                  ),
                const Divider(height: 22),
                Text('Event', style: theme.textTheme.labelSmall),
                const SizedBox(height: 4),
                Text(
                  invoice.eventName.isNotEmpty
                      ? invoice.eventName
                      : invoice.eventType,
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  '${invoice.eventType} • ${DateFormatter.formatIso(invoice.eventDate)}',
                  style: theme.textTheme.bodyMedium,
                ),
                if (invoice.eventVenue.isNotEmpty)
                  Text(
                    'Venue: ${invoice.eventVenue}',
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Line Items Snapshot', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ...invoice.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.serviceName,
                            style: theme.textTheme.titleMedium,
                          ),
                          if (item.packageName != null &&
                              item.packageName!.isNotEmpty &&
                              !item.isPackageDiscountLine)
                            Text(
                              item.packageName!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          Text(
                            '${CurrencyFormatter.format(item.unitPrice)} × ${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unitType}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(item.totalPrice),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            color: theme.colorScheme.primary.withValues(alpha: 0.06),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Subtotal'),
                    Text(CurrencyFormatter.format(invoice.subtotal)),
                  ],
                ),
                if (invoice.discountAmount > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Discount',
                        style: TextStyle(color: AppTheme.statusSuccess),
                      ),
                      Text(
                        '- ${CurrencyFormatter.format(invoice.discountAmount)}',
                        style: const TextStyle(color: AppTheme.statusSuccess),
                      ),
                    ],
                  ),
                ],
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Grand Total', style: theme.textTheme.titleLarge),
                    Text(
                      CurrencyFormatter.format(invoice.grandTotal),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _previewPdf(context, ref, invoice),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Preview PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _sharePdf(context, ref, invoice),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share PDF'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _previewPdf(
    BuildContext context,
    WidgetRef ref,
    Invoice invoice,
  ) async {
    final branding =
        ref.read(brandingProvider).valueOrNull ?? defaultBrandingFallback;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('${invoice.invoiceNumber} Preview')),
          body: PdfPreview(
            build: (_) => InvoicePdfService.buildInvoicePdf(
              invoice: invoice,
              profile: branding.profile,
            ),
            canChangeOrientation: false,
            canChangePageFormat: false,
          ),
        ),
      ),
    );
  }

  Future<void> _sharePdf(
    BuildContext context,
    WidgetRef ref,
    Invoice invoice,
  ) async {
    final branding =
        ref.read(brandingProvider).valueOrNull ?? defaultBrandingFallback;
    final bytes = await InvoicePdfService.buildInvoicePdf(
      invoice: invoice,
      profile: branding.profile,
    );
    final file = await InvoicePdfService.savePdfFile(
      invoice: invoice,
      bytes: bytes,
    );
    await ref
        .read(invoiceListProvider.notifier)
        .updatePdfPath(invoice.id, file.path);
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: '${invoice.invoiceNumber} - ${invoice.eventName}',
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    Invoice invoice,
    String action,
  ) async {
    switch (action) {
      case 'edit':
        ref.read(invoiceWizardProvider.notifier).loadFromInvoice(invoice);
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreateInvoiceScreen()),
        );
        break;
      case 'duplicate':
        final copy = await ref
            .read(invoiceListProvider.notifier)
            .duplicateInvoice(invoice);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Duplicated as ${copy.invoiceNumber}')),
          );
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => InvoiceDetailScreen(invoiceId: copy.id),
            ),
          );
        }
        break;
      case 'regenerate':
        await _sharePdf(context, ref, invoice);
        break;
      case 'cancel':
        final confirmed = await showConfirmDialog(
          context: context,
          title: 'Cancel Invoice',
          message:
              'Mark ${invoice.invoiceNumber} as cancelled? This keeps the record in history.',
          confirmLabel: 'Cancel Invoice',
          isDestructive: true,
        );
        if (confirmed) {
          await ref
              .read(invoiceListProvider.notifier)
              .updateStatus(invoice.id, 'cancelled');
        }
        break;
    }
  }
}
