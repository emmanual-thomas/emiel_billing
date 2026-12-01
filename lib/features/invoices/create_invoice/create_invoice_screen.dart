import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/invoice_wizard_provider.dart';
import 'step_customer.dart';
import 'step_event.dart';
import 'step_items.dart';
import 'step_pdf.dart';
import 'step_summary.dart';

class CreateInvoiceScreen extends ConsumerStatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  ConsumerState<CreateInvoiceScreen> createState() =>
      _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends ConsumerState<CreateInvoiceScreen> {
  int _currentStep = 0;

  static const _stepTitles = [
    'Customer',
    'Event',
    'Services',
    'Summary',
    'PDF',
  ];

  @override
  Widget build(BuildContext context) {
    final wizard = ref.watch(invoiceWizardProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          wizard.editingInvoiceId != null
              ? 'Edit ${wizard.existingInvoiceNumber ?? 'Invoice'}'
              : 'Create Invoice',
        ),
      ),
      body: Column(
        children: [
          // Compact mobile step indicator
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: List.generate(_stepTitles.length, (idx) {
                final isActive = idx == _currentStep;
                final isDone = idx < _currentStep;
                return Expanded(
                  child: GestureDetector(
                    onTap: idx <= _currentStep
                        ? () => setState(() => _currentStep = idx)
                        : null,
                    child: Column(
                      children: [
                        Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: isActive || isDone
                                ? theme.colorScheme.primary
                                : theme.dividerColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _stepTitles[idx],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isActive ? FontWeight.w700 : FontWeight.w500,
                            color: isActive
                                ? theme.colorScheme.primary
                                : theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _currentStep,
              children: const [
                StepCustomer(),
                StepEvent(),
                StepItems(),
                StepSummary(),
                StepPdf(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _currentStep < 4
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  border: Border(top: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  children: [
                    if (_currentStep > 0) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              setState(() => _currentStep = _currentStep - 1),
                          child: const Text('Back'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: () => _handleNext(wizard),
                        child: Text(
                          _currentStep == 3 ? 'Preview PDF' : 'Continue',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  void _handleNext(InvoiceWizardState wizard) {
    if (_currentStep == 0 && wizard.customerName.trim().isEmpty) {
      _showMsg('Please select or enter a customer name.');
      return;
    }
    if (_currentStep == 1 && wizard.eventName.trim().isEmpty) {
      _showMsg('Please enter an event name.');
      return;
    }
    if (_currentStep == 2 && !wizard.hasItems) {
      _showMsg('Please add at least one service or package.');
      return;
    }
    setState(() => _currentStep++);
  }

  void _showMsg(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }
}
