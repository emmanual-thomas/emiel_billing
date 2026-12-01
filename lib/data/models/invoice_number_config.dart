class InvoiceNumberConfig {
  const InvoiceNumberConfig({
    this.id = 1,
    this.prefix = 'INV-',
    this.nextNumber = 1001,
    this.padding = 4,
  });

  final int id;
  final String prefix;
  final int nextNumber;
  final int padding;

  String formatNumber(int number) {
    return '$prefix${number.toString().padLeft(padding, '0')}';
  }

  String get previewNext => formatNumber(nextNumber);

  InvoiceNumberConfig copyWith({
    int? id,
    String? prefix,
    int? nextNumber,
    int? padding,
  }) {
    return InvoiceNumberConfig(
      id: id ?? this.id,
      prefix: prefix ?? this.prefix,
      nextNumber: nextNumber ?? this.nextNumber,
      padding: padding ?? this.padding,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'prefix': prefix,
      'next_number': nextNumber,
      'padding': padding,
    };
  }

  factory InvoiceNumberConfig.fromMap(Map<String, dynamic> map) {
    return InvoiceNumberConfig(
      id: map['id'] as int? ?? 1,
      prefix: map['prefix'] as String? ?? 'INV-',
      nextNumber: map['next_number'] as int? ?? 1001,
      padding: map['padding'] as int? ?? 4,
    );
  }
}
