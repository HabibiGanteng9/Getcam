
import 'package:flutter/material.dart';

/// Logo resmi GetCam.
class BrandLogo extends StatelessWidget {
  final double fontSize;
  final Color? color;
  final bool showDots;
  final bool markOnly;

  const BrandLogo({
    super.key,
    this.fontSize = 28,
    this.color,
    this.showDots = true,
    this.markOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = fontSize * 2.4;

    return Image.asset(
      markOnly
          ? 'assets/images/logo_mark.png'
          : 'assets/images/getcam_logo.png',
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      semanticLabel: 'GetCam',
      errorBuilder: (context, error, stackTrace) {
        return Text(
          'GetCam',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: color ?? Theme.of(context).colorScheme.primary,
          ),
        );
      },
    );
  }
}
