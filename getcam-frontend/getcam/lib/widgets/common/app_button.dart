import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';

/// Tombol utama dan sekunder GetCam.
///
/// Selalu penuh lebar secara bawaan supaya tinggi dan radius konsisten di
/// seluruh aplikasi; beri `expanded: false` untuk tombol sebaris.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool secondary;
  final bool destructive;
  final bool expanded;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.secondary = false,
    this.destructive = false,
    this.expanded = true,
  });

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.destructive = false,
    this.expanded = true,
  }) : secondary = true;

  Color get _foreground {
    if (secondary) return destructive ? AppTheme.errorRed : AppTheme.ink;
    return Colors.white;
  }

  Color get _background {
    if (secondary) return AppTheme.surface;
    return destructive ? AppTheme.errorRed : AppTheme.accentStrong;
  }

  @override
  Widget build(BuildContext context) {
    final content = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(_foreground),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: _foreground),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _foreground,
                ),
              ),
            ],
          );

    final button = SizedBox(
      height: AppTheme.buttonHeight,
      child: secondary
          ? OutlinedButton(
              onPressed: isLoading ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: _foreground,
                backgroundColor: _background,
                side: BorderSide(
                  color: destructive ? AppTheme.errorRed : AppTheme.line,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
              ),
              child: content,
            )
          : ElevatedButton(
              onPressed: isLoading ? null : onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: _background,
                foregroundColor: _foreground,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                ),
              ),
              child: content,
            ),
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
