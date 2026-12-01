import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';

/// Wordmark `getcam` dengan dua titik di atasnya.
///
/// Dipakai di layar masuk, daftar, lupa password, dan kepala halaman beranda.
class BrandLogo extends StatelessWidget {
  final double fontSize;
  final Color? color;
  final bool showDots;

  const BrandLogo({
    super.key,
    this.fontSize = 28,
    this.color,
    this.showDots = true,
  });

  @override
  Widget build(BuildContext context) {
    final ink = color ?? AppTheme.primary;
    final dotSize = fontSize * 0.19;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDots) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Dot(size: dotSize, color: ink),
              const SizedBox(width: 5),
              _Dot(size: dotSize, color: ink),
            ],
          ),
          SizedBox(height: fontSize * 0.1),
        ],
        Text(
          'getcam',
          style: GoogleFonts.poppins(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: ink,
            letterSpacing: -0.5,
            height: 1.1,
          ),
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final double size;
  final Color color;

  const _Dot({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
