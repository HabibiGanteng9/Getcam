import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../utils/formatters.dart';

/// Pasangan latar lembut + warna pekat untuk sebuah status.
class StatusTone {
  final Color foreground;
  final Color background;

  const StatusTone(this.foreground, this.background);

  static StatusTone of(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'pending':
        return const StatusTone(AppTheme.warning, AppTheme.warningSoft);
      case 'paid':
        return const StatusTone(AppTheme.accentStrong, AppTheme.accentSoft);
      case 'active':
        return const StatusTone(AppTheme.info, AppTheme.infoSoft);
      case 'completed':
        return const StatusTone(AppTheme.successGreen, AppTheme.successSoft);
      case 'cancelled':
        return const StatusTone(AppTheme.errorRed, AppTheme.dangerSoft);
      default:
        return const StatusTone(AppTheme.inkSoft, AppTheme.canvas);
    }
  }
}

/// Pil status penyewaan: titik 6 px + label.
class RentalStatusBadge extends StatelessWidget {
  final String? status;
  final String? label;

  const RentalStatusBadge({super.key, required this.status, this.label});

  @override
  Widget build(BuildContext context) {
    final tone = StatusTone.of(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: tone.foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label ?? Formatters.statusRental(status),
            style: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: tone.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Penanda langkah mendatar: selesai, aktif, belum.
class StepIndicator extends StatelessWidget {
  final List<String> labels;
  final int currentIndex;

  const StepIndicator({
    super.key,
    required this.labels,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(labels.length, (index) {
        final done = index < currentIndex;
        final active = index == currentIndex;
        final color = done
            ? AppTheme.successGreen
            : active
                ? AppTheme.accentStrong
                : AppTheme.line;

        return Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: done || active ? color : AppTheme.canvas,
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 1.5),
                    ),
                    child: done
                        ? const Icon(
                            Icons.check_rounded,
                            size: 12,
                            color: Colors.white,
                          )
                        : Center(
                            child: Text(
                              '${index + 1}',
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: active ? Colors.white : AppTheme.muted,
                              ),
                            ),
                          ),
                  ),
                  if (index < labels.length - 1)
                    Expanded(
                      child: Container(
                        height: 1.5,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: done ? AppTheme.successGreen : AppTheme.line,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                labels[index],
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active
                      ? AppTheme.ink
                      : done
                          ? AppTheme.inkSoft
                          : AppTheme.muted,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
