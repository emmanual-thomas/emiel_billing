import 'invoice_item.dart';

class Invoice {
  const Invoice({
    required this.id,
    required this.invoiceNumber,
    required this.invoiceDate,
    required this.status, // 'draft', 'generated', 'cancelled'
    this.customerId,
    required this.customerName,
    required this.customerPhone,
    this.customerEmail = '',
    this.customerAddress = '',
    required this.eventName,
    required this.eventType,
    required this.eventDate,
    required this.eventVenue,
    this.eventNotes = '',
    required this.subtotal,
    required this.discountType, // 'fixed', 'percentage'
    required this.discountValue,
    required this.discountAmount,
    required this.grandTotal,
    this.notes = '',
    this.terms = '',
    this.footer = '',
    this.pdfPath,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  final String id;
  final String invoiceNumber;
  final String invoiceDate;
  final String status;

  // Independent customer snapshot
  final String? customerId;
  final String customerName;
  final String customerPhone;
  final String customerEmail;
  final String customerAddress;

  // Independent event snapshot
  final String eventName;
  final String eventType;
  final String eventDate;
  final String eventVenue;
  final String eventNotes;

  // Totals (NO GST)
  final double subtotal;
  final String discountType;
  final double discountValue;
  final double discountAmount;
  final double grandTotal;

  // Snapshot text
  final String notes;
  final String terms;
  final String footer;
  final String? pdfPath;
  final String createdAt;
  final String updatedAt;

  final List<InvoiceItem> items;

  Invoice copyWith({
    String? id,
    String? invoiceNumber,
    String? invoiceDate,
    String? status,
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? customerAddress,
    String? eventName,
    String? eventType,
    String? eventDate,
    String? eventVenue,
    String? eventNotes,
    double? subtotal,
    String? discountType,
    double? discountValue,
    double? discountAmount,
    double? grandTotal,
    String? notes,
    String? terms,
    String? footer,
    String? pdfPath,
    String? createdAt,
    String? updatedAt,
    List<InvoiceItem>? items,
  }) {
    return Invoice(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      status: status ?? this.status,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      customerAddress: customerAddress ?? this.customerAddress,
      eventName: eventName ?? this.eventName,
      eventType: eventType ?? this.eventType,
      eventDate: eventDate ?? this.eventDate,
      eventVenue: eventVenue ?? this.eventVenue,
      eventNotes: eventNotes ?? this.eventNotes,
      subtotal: subtotal ?? this.subtotal,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      discountAmount: discountAmount ?? this.discountAmount,
      grandTotal: grandTotal ?? this.grandTotal,
      notes: notes ?? this.notes,
      terms: terms ?? this.terms,
      footer: footer ?? this.footer,
      pdfPath: pdfPath ?? this.pdfPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_number': invoiceNumber,
      'invoice_date': invoiceDate,
      'status': status,
      'customer_id': customerId,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'customer_email': customerEmail,
      'customer_address': customerAddress,
      'event_name': eventName,
      'event_type': eventType,
      'event_date': eventDate,
      'event_venue': eventVenue,
      'event_notes': eventNotes,
      'subtotal': subtotal,
      'discount_type': discountType,
      'discount_value': discountValue,
      'discount_amount': discountAmount,
      'grand_total': grandTotal,
      'notes': notes,
      'terms': terms,
      'footer': footer,
      'pdf_path': pdfPath,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory Invoice.fromMap(
    Map<String, dynamic> map, {
    List<InvoiceItem> items = const [],
  }) {
    return Invoice(
      id: map['id'] as String,
      invoiceNumber: map['invoice_number'] as String,
      invoiceDate: map['invoice_date'] as String,
      status: map['status'] as String? ?? 'draft',
      customerId: map['customer_id'] as String?,
      customerName: map['customer_name'] as String,
      customerPhone: map['customer_phone'] as String? ?? '',
      customerEmail: map['customer_email'] as String? ?? '',
      customerAddress: map['customer_address'] as String? ?? '',
      eventName: map['event_name'] as String? ?? '',
      eventType: map['event_type'] as String? ?? '',
      eventDate: map['event_date'] as String? ?? '',
      eventVenue: map['event_venue'] as String? ?? '',
      eventNotes: map['event_notes'] as String? ?? '',
      subtotal: (map['subtotal'] as num).toDouble(),
      discountType: map['discount_type'] as String? ?? 'fixed',
      discountValue: (map['discount_value'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (map['discount_amount'] as num?)?.toDouble() ?? 0.0,
      grandTotal: (map['grand_total'] as num).toDouble(),
      notes: map['notes'] as String? ?? '',
      terms: map['terms'] as String? ?? '',
      footer: map['footer'] as String? ?? '',
      pdfPath: map['pdf_path'] as String?,
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
      items: items,
    );
  }
}
