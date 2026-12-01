import 'dart:io';
import 'package:flutter/material.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.logoPath,
    this.size = 40,
    this.borderRadius = 12,
  });

  final String? logoPath;
  final double size;
  final double borderRadius;

  static const String defaultAssetPath = 'assets/images/emiel_logo.png';

  @override
  Widget build(BuildContext context) {
    final hasCustomFile =
        logoPath != null && logoPath!.isNotEmpty && File(logoPath!).existsSync();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Theme.of(context).dividerColor,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasCustomFile
          ? Image.file(
              File(logoPath!),
              fit: BoxFit.contain,
            )
          : Image.asset(
              defaultAssetPath,
              fit: BoxFit.contain,
            ),
    );
  }
}
