import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';

/// Pengatur jumlah barang: − [n] +.
///
/// Tombol minimal 44×44 dp agar nyaman disentuh di ponsel.
class QuantityStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int>? onChanged;
  final bool compact;

  const QuantityStepper({
    super.key,
    required this.value,
    this.min = 1,
    this.max = 99,
    this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = compact ? 32.0 : 40.0;
    final canDecrease = onChanged != null && value > min;
    final canIncrease = onChanged != null && value < max;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            size: size,
            onPressed: canDecrease ? () => onChanged!(value - 1) : null,
            tooltip: 'Kurangi jumlah',
          ),
          Container(
            constraints: BoxConstraints(minWidth: size),
            alignment: Alignment.center,
            child: Text(
              '$value',
              style: AppTheme.tabular(
                fontSize: compact ? 13 : 14,
                weight: FontWeight.w600,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            size: size,
            onPressed: canIncrease ? () => onChanged!(value + 1) : null,
            tooltip: 'Tambah jumlah',
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback? onPressed;
  final String tooltip;

  const _StepButton({
    required this.icon,
    required this.size,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: 18,
            color: onPressed == null ? AppTheme.muted : AppTheme.ink,
          ),
        ),
      ),
    );
  }
}

/// Kolom tanggal yang bisa ditekan, dengan label kecil di atasnya.
class DateFieldTile extends StatelessWidget {
  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback? onTap;

  const DateFieldTile({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = 'Pilih tanggal',
  });

  @override
  Widget build(BuildContext context) {
    final filled = value != null && value!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppTheme.inkSoft,
          ),
        ),
        const SizedBox(height: 6),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            child: Container(
              height: AppTheme.inputHeight,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                border: Border.all(color: AppTheme.line),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 17,
                    color: AppTheme.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      filled ? value! : placeholder,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: filled ? FontWeight.w500 : FontWeight.w400,
                        color: filled ? AppTheme.ink : AppTheme.muted,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: AppTheme.muted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
