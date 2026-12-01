import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../providers/invoice_wizard_provider.dart';

class StepSummary extends ConsumerStatefulWidget {
  const StepSummary({super.key});

  @override
  ConsumerState<StepSummary> createState() => _StepSummaryState();
}

class _StepSummaryState extends ConsumerState<StepSummary> {
  late final TextEditingController _discountCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _termsCtrl;

  @override
  void initState() {
    super.initState();
    final w = ref.read(invoiceWizardProvider);
    _discountCtrl = TextEditingController(
      text: w.discountValue > 0 ? w.discountValue.toStringAsFixed(0) : '',
    );
    _notesCtrl = TextEditingController(text: w.notes);
    _termsCtrl = TextEditingController(text: w.terms);
  }

  @override
  void dispose() {
    _discountCtrl.dispose();
    _notesCtrl.dispose();
    _termsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wizard = ref.watch(invoiceWizardProvider);
    final notifier = ref.read(invoiceWizardProvider.notifier);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('Billing Summary', style: theme.textTheme.titleLarge),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal'),
                  Text(
                    CurrencyFormatter.format(wizard.subtotal),
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'fixed',
                    label: Text('Fixed Discount (₹)'),
                  ),
                  ButtonSegment(
                    value: 'percentage',
                    label: Text('Percentage (%)'),
                  ),
                ],
                selected: {wizard.discountType},
                onSelectionChanged: (sel) {
                  notifier.updateBillingSummary(discountType: sel.first);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _discountCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: wizard.discountType == 'percentage'
                      ? 'Discount Percentage (%)'
                      : 'Discount Amount (₹)',
                  prefixText: wizard.discountType == 'fixed' ? '₹ ' : null,
                  suffixText:
                      wizard.discountType == 'percentage' ? '%' : null,
                ),
                onChanged: (v) {
                  final parsed = double.tryParse(v.trim()) ?? 0;
                  notifier.updateBillingSummary(
                    discountValue: parsed < 0 ? 0 : parsed,
                  );
                },
              ),
              if (wizard.discountAmount > 0) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Discount Applied',
                      style: TextStyle(color: AppTheme.statusSuccess),
                    ),
                    Text(
                      '- ${CurrencyFormatter.format(wizard.discountAmount)}',
                      style: const TextStyle(
                        color: AppTheme.statusSuccess,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Grand Total', style: theme.textTheme.titleLarge),
                  Text(
                    CurrencyFormatter.format(wizard.grandTotal),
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
        const SizedBox(height: 14),
        TextField(
          controller: _notesCtrl,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Invoice Notes',
            hintText: 'Any special billing notes for the client...',
          ),
          onChanged: (v) => notifier.updateBillingSummary(notes: v),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _termsCtrl,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Terms & Conditions',
          ),
          onChanged: (v) => notifier.updateBillingSummary(terms: v),
        ),
      ],
    );
  }
}
