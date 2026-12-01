import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../providers/invoice_wizard_provider.dart';

class StepEvent extends ConsumerStatefulWidget {
  const StepEvent({super.key});

  @override
  ConsumerState<StepEvent> createState() => _StepEventState();
}

class _StepEventState extends ConsumerState<StepEvent> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _notesCtrl;

  static const _eventTypes = [
    'Wedding',
    'Reception',
    'Engagement',
    'Corporate Event',
    'Birthday Party',
    'Anniversary',
    'Concert / Gala',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final w = ref.read(invoiceWizardProvider);
    _nameCtrl = TextEditingController(text: w.eventName);
    _venueCtrl = TextEditingController(text: w.eventVenue);
    _notesCtrl = TextEditingController(text: w.eventNotes);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _venueCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wizard = ref.watch(invoiceWizardProvider);
    final notifier = ref.read(invoiceWizardProvider.notifier);
    final theme = Theme.of(context);

    final parsedDate = DateTime.tryParse(wizard.eventDate) ?? DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('Event Details', style: theme.textTheme.titleLarge),
        const SizedBox(height: 14),
        TextField(
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Event Name *',
            hintText: 'e.g., Arjun & Meera Wedding',
            prefixIcon: Icon(Icons.celebration_outlined),
          ),
          onChanged: (v) => notifier.updateEventDetails(eventName: v),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          initialValue: _eventTypes.contains(wizard.eventType)
              ? wizard.eventType
              : _eventTypes.first,
          decoration: const InputDecoration(
            labelText: 'Event Type',
            prefixIcon: Icon(Icons.category_outlined),
          ),
          items: _eventTypes
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (v) {
            if (v != null) notifier.updateEventDetails(eventType: v);
          },
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: parsedDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
            );
            if (picked != null) {
              notifier.updateEventDetails(eventDate: picked.toIso8601String());
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Event Date',
              prefixIcon: Icon(Icons.calendar_today_outlined),
            ),
            child: Text(DateFormatter.format(parsedDate)),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _venueCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Event Venue',
            hintText: 'e.g., Taj West End, Bengaluru',
            prefixIcon: Icon(Icons.location_city_outlined),
          ),
          onChanged: (v) => notifier.updateEventDetails(eventVenue: v),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _notesCtrl,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Additional Event Notes',
            hintText: 'Timings, special requests, setup access...',
          ),
          onChanged: (v) => notifier.updateEventDetails(eventNotes: v),
        ),
      ],
    );
  }
}
