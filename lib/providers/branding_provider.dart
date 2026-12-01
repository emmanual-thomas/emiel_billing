import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../data/models/business_profile.dart';
import '../data/models/invoice_number_config.dart';
import 'database_provider.dart';

class BrandingState {
  const BrandingState({
    required this.profile,
    required this.numberConfig,
  });

  final BusinessProfile profile;
  final InvoiceNumberConfig numberConfig;

  Color get primaryColor => Color(profile.primaryColorHex);
  Color get secondaryColor => Color(profile.secondaryColorHex);

  ThemeMode get themeMode {
    switch (profile.themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}

class BrandingNotifier extends AsyncNotifier<BrandingState> {
  @override
  Future<BrandingState> build() async {
    final repo = ref.watch(businessRepositoryProvider);
    final profile = await repo.getProfile();
    final config = await repo.getInvoiceNumberConfig();
    return BrandingState(profile: profile, numberConfig: config);
  }

  Future<void> updateProfile(BusinessProfile profile) async {
    final repo = ref.read(businessRepositoryProvider);
    await repo.saveProfile(profile);
    final current = state.valueOrNull;
    state = AsyncData(
      BrandingState(
        profile: profile,
        numberConfig: current?.numberConfig ?? const InvoiceNumberConfig(),
      ),
    );
  }

  Future<void> updateInvoiceNumberConfig(InvoiceNumberConfig config) async {
    final repo = ref.read(businessRepositoryProvider);
    await repo.saveInvoiceNumberConfig(config);
    final current = state.valueOrNull;
    state = AsyncData(
      BrandingState(
        profile: current?.profile ??
            const BusinessProfile(
              businessName: 'Emiel Events & Co.',
              phone: '',
              email: '',
              address: '',
              website: '',
              invoiceFooter: '',
              defaultTerms: '',
            ),
        numberConfig: config,
      ),
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

final brandingProvider =
    AsyncNotifierProvider<BrandingNotifier, BrandingState>(
  BrandingNotifier.new,
);

final defaultBrandingFallback = BrandingState(
  profile: const BusinessProfile(
    businessName: 'Emiel Event Planners',
    phone: '',
    email: '',
    address: '',
    website: '',
    invoiceFooter: '',
    defaultTerms: '',
    primaryColorHex: 0xFF7C3AED,
    secondaryColorHex: 0xFFA78BFA,
  ),
  numberConfig: const InvoiceNumberConfig(),
);

ThemeData buildAppLightTheme(BrandingState branding) => AppTheme.buildLightTheme(
      primaryColor: branding.primaryColor,
      secondaryColor: branding.secondaryColor,
    );

ThemeData buildAppDarkTheme(BrandingState branding) => AppTheme.buildDarkTheme(
      primaryColor: branding.primaryColor,
      secondaryColor: branding.secondaryColor,
    );
