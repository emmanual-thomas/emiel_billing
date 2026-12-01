class BusinessProfile {
  const BusinessProfile({
    this.id = 1,
    required this.businessName,
    this.logoPath,
    required this.phone,
    required this.email,
    required this.address,
    required this.website,
    required this.invoiceFooter,
    required this.defaultTerms,
    this.primaryColorHex = 0xFF7C3AED,
    this.secondaryColorHex = 0xFFA78BFA,
    this.themeMode = 'system',
    this.defaultDiscountType = 'fixed',
    this.defaultDiscountValue = 0,
  });

  final int id;
  final String businessName;
  final String? logoPath;
  final String phone;
  final String email;
  final String address;
  final String website;
  final String invoiceFooter;
  final String defaultTerms;
  final int primaryColorHex;
  final int secondaryColorHex;
  final String themeMode; // 'light', 'dark', 'system'
  final String defaultDiscountType; // 'fixed', 'percentage'
  final double defaultDiscountValue;

  BusinessProfile copyWith({
    int? id,
    String? businessName,
    String? logoPath,
    bool clearLogo = false,
    String? phone,
    String? email,
    String? address,
    String? website,
    String? invoiceFooter,
    String? defaultTerms,
    int? primaryColorHex,
    int? secondaryColorHex,
    String? themeMode,
    String? defaultDiscountType,
    double? defaultDiscountValue,
  }) {
    return BusinessProfile(
      id: id ?? this.id,
      businessName: businessName ?? this.businessName,
      logoPath: clearLogo ? null : (logoPath ?? this.logoPath),
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      website: website ?? this.website,
      invoiceFooter: invoiceFooter ?? this.invoiceFooter,
      defaultTerms: defaultTerms ?? this.defaultTerms,
      primaryColorHex: primaryColorHex ?? this.primaryColorHex,
      secondaryColorHex: secondaryColorHex ?? this.secondaryColorHex,
      themeMode: themeMode ?? this.themeMode,
      defaultDiscountType: defaultDiscountType ?? this.defaultDiscountType,
      defaultDiscountValue: defaultDiscountValue ?? this.defaultDiscountValue,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'business_name': businessName,
      'logo_path': logoPath,
      'phone': phone,
      'email': email,
      'address': address,
      'website': website,
      'invoice_footer': invoiceFooter,
      'default_terms': defaultTerms,
      'primary_color': primaryColorHex,
      'secondary_color': secondaryColorHex,
      'theme_mode': themeMode,
      'default_discount_type': defaultDiscountType,
      'default_discount_value': defaultDiscountValue,
    };
  }

  factory BusinessProfile.fromMap(Map<String, dynamic> map) {
    return BusinessProfile(
      id: map['id'] as int? ?? 1,
      businessName: map['business_name'] as String? ?? 'Emiel Events & Co.',
      logoPath: map['logo_path'] as String?,
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      address: map['address'] as String? ?? '',
      website: map['website'] as String? ?? '',
      invoiceFooter: map['invoice_footer'] as String? ??
          'Thank you for choosing us to make your event unforgettable!',
      defaultTerms: map['default_terms'] as String? ??
          '1. 50% advance payment required to confirm the booking.\n2. Balance due on or before the event date.',
      primaryColorHex: map['primary_color'] as int? ?? 0xFF7C3AED,
      secondaryColorHex: map['secondary_color'] as int? ?? 0xFFA78BFA,
      themeMode: map['theme_mode'] as String? ?? 'system',
      defaultDiscountType: map['default_discount_type'] as String? ?? 'fixed',
      defaultDiscountValue:
          (map['default_discount_value'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
