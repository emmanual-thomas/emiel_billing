import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'features/navigation/main_shell.dart';
import 'providers/branding_provider.dart';

class EmielBillingApp extends ConsumerWidget {
  const EmielBillingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branding =
        ref.watch(brandingProvider).valueOrNull ?? defaultBrandingFallback;

    return MaterialApp(
      title: branding.profile.businessName,
      debugShowCheckedModeBanner: false,
      theme: buildAppLightTheme(branding),
      darkTheme: buildAppDarkTheme(branding),
      themeMode: branding.themeMode,
      home: const MainShell(),
    );
  }
}
