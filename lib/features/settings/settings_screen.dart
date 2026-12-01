import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../providers/branding_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/database_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/package_provider.dart';
import '../../providers/service_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _brandPalettes = <(String, int, int)>[
    ('Royal Violet', 0xFF7C3AED, 0xFFA78BFA),
    ('Midnight Indigo', 0xFF1E1B4B, 0xFF6366F1),
    ('Emerald Luxe', 0xFF047857, 0xFF34D399),
    ('Crimson Gala', 0xFFBE123C, 0xFFFB7185),
    ('Amber Gold', 0xFFB45309, 0xFFFBBF24),
  ];

  @override
  Widget build(BuildContext context) {
    final branding =
        ref.watch(brandingProvider).valueOrNull ?? defaultBrandingFallback;
    final profile = branding.profile;
    final numCfg = branding.numberConfig;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text('Business Profile', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickLogo(ref, branding),
                      child: Stack(
                        children: [
                          BrandLogo(
                            logoPath: profile.logoPath,
                            size: 56,
                            borderRadius: 14,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.edit_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.businessName,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            profile.phone.isNotEmpty
                                ? profile.phone
                                : 'Tap to configure business details',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _editBusinessProfile(context, branding),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text('Invoice Settings', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.tag_rounded),
                  title: const Text('Invoice Numbering'),
                  subtitle: Text('Next: ${numCfg.previewNext}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editInvoiceSettings(context, branding),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text('Appearance & Brand Colours', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Theme Mode'),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'system', label: Text('System')),
                    ButtonSegment(value: 'light', label: Text('Light')),
                    ButtonSegment(value: 'dark', label: Text('Dark')),
                  ],
                  selected: {profile.themeMode},
                  onSelectionChanged: (sel) {
                    ref.read(brandingProvider.notifier).updateProfile(
                          profile.copyWith(themeMode: sel.first),
                        );
                  },
                ),
                const SizedBox(height: 16),
                const Text('Brand Colour Palette'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _brandPalettes.map((palette) {
                    final selected = profile.primaryColorHex == palette.$2;
                    return InkWell(
                      onTap: () {
                        ref.read(brandingProvider.notifier).updateProfile(
                              profile.copyWith(
                                primaryColorHex: palette.$2,
                                secondaryColorHex: palette.$3,
                              ),
                            );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? Color(palette.$2)
                                : theme.dividerColor,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: Color(palette.$2),
                            ),
                            const SizedBox(width: 8),
                            Text(palette.$1),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text('Data Management (Offline Backup)',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.upload_file_outlined),
                  title: const Text('Export Database Backup'),
                  subtitle: const Text(
                    'Save and share a full JSON backup of all data',
                  ),
                  onTap: _exportBackup,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.restore_rounded),
                  title: const Text('Restore Database Backup'),
                  subtitle: const Text('Import a previously exported backup'),
                  onTap: _restoreBackup,
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.delete_forever_outlined,
                    color: AppTheme.statusError,
                  ),
                  title: const Text(
                    'Clear Application Data',
                    style: TextStyle(color: AppTheme.statusError),
                  ),
                  subtitle: const Text('Reset database to default state'),
                  onTap: _clearData,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLogo(WidgetRef ref, BrandingState branding) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final ext = p.extension(picked.path);
    final dest = File(p.join(dir.path, 'business_logo$ext'));
    await File(picked.path).copy(dest.path);

    await ref
        .read(brandingProvider.notifier)
        .updateProfile(branding.profile.copyWith(logoPath: dest.path));
  }

  Future<void> _editBusinessProfile(
    BuildContext context,
    BrandingState branding,
  ) async {
    final p = branding.profile;
    final nameCtrl = TextEditingController(text: p.businessName);
    final phoneCtrl = TextEditingController(text: p.phone);
    final emailCtrl = TextEditingController(text: p.email);
    final addrCtrl = TextEditingController(text: p.address);
    final webCtrl = TextEditingController(text: p.website);
    final footerCtrl = TextEditingController(text: p.invoiceFooter);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Business Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Business Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addrCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: webCtrl,
                decoration: const InputDecoration(labelText: 'Website'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: footerCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Invoice Footer'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await ref.read(brandingProvider.notifier).updateProfile(
            p.copyWith(
              businessName: nameCtrl.text.trim(),
              phone: phoneCtrl.text.trim(),
              email: emailCtrl.text.trim(),
              address: addrCtrl.text.trim(),
              website: webCtrl.text.trim(),
              invoiceFooter: footerCtrl.text.trim(),
            ),
          );
    }
  }

  Future<void> _editInvoiceSettings(
    BuildContext context,
    BrandingState branding,
  ) async {
    final prefixCtrl =
        TextEditingController(text: branding.numberConfig.prefix);
    final nextCtrl = TextEditingController(
      text: branding.numberConfig.nextNumber.toString(),
    );
    final termsCtrl = TextEditingController(text: branding.profile.defaultTerms);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Invoice Settings'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: prefixCtrl,
                decoration:
                    const InputDecoration(labelText: 'Invoice Number Prefix'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nextCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Next Invoice Number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: termsCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Default Terms & Conditions',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final nextNum = int.tryParse(nextCtrl.text.trim()) ??
          branding.numberConfig.nextNumber;
      await ref.read(brandingProvider.notifier).updateInvoiceNumberConfig(
            branding.numberConfig.copyWith(
              prefix: prefixCtrl.text.trim(),
              nextNumber: nextNum,
            ),
          );
      await ref.read(brandingProvider.notifier).updateProfile(
            branding.profile.copyWith(defaultTerms: termsCtrl.text.trim()),
          );
    }
  }

  Future<void> _exportBackup() async {
    final file = await ref.read(backupRepositoryProvider).exportBackupToFile();
    await Share.shareXFiles([XFile(file.path)], subject: 'Emiel Billing Backup');
  }

  Future<void> _restoreBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.single.path == null) return;

    await ref
        .read(backupRepositoryProvider)
        .restoreFromFile(File(result.files.single.path!));

    ref.invalidate(brandingProvider);
    ref.invalidate(serviceListProvider);
    ref.invalidate(packageListProvider);
    ref.invalidate(customerListProvider);
    ref.invalidate(invoiceListProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    }
  }

  Future<void> _clearData() async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Clear All Data',
      message:
          'This will erase all invoices, customers, custom services, and packages, and reset to defaults.',
      confirmLabel: 'Clear Everything',
      isDestructive: true,
    );
    if (!confirmed) return;

    await ref.read(databaseHelperProvider).clearAllData();
    ref.invalidate(brandingProvider);
    ref.invalidate(serviceListProvider);
    ref.invalidate(packageListProvider);
    ref.invalidate(customerListProvider);
    ref.invalidate(invoiceListProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Application data reset to defaults.')),
      );
    }
  }
}
