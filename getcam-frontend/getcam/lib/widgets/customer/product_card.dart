import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../models/product_model.dart';
import '../../utils/formatters.dart';

/// Ikon dan warna pengganti saat foto produk tidak tersedia atau gagal
/// dimuat. Satu tempat untuk seluruh layar customer.
class CategoryVisual {
  CategoryVisual._();

  static IconData icon(String categoryName) {
    switch (categoryName.toLowerCase()) {
      case 'kamera':
        return Icons.photo_camera_rounded;
      case 'lensa':
        return Icons.camera_rounded;
      case 'stabilizer':
        return Icons.videocam_rounded;
      case 'lighting':
        return Icons.light_mode_rounded;
      case 'audio':
        return Icons.mic_rounded;
      case 'drone':
        return Icons.flight_rounded;
      case 'background & studio':
        return Icons.wallpaper_rounded;
      case 'grip & rigging':
        return Icons.construction_rounded;
      case 'monitor & recorder':
        return Icons.monitor_rounded;
      case 'penyimpanan':
        return Icons.sd_storage_rounded;
      default:
        return Icons.inventory_rounded;
    }
  }

  static Color color(String categoryName) {
    switch (categoryName.toLowerCase()) {
      case 'kamera':
        return AppTheme.accentStrong;
      case 'lensa':
        return const Color(0xFF7C3AED);
      case 'stabilizer':
        return const Color(0xFF059669);
      case 'lighting':
        return const Color(0xFFB45309);
      case 'audio':
        return const Color(0xFFDC2626);
      case 'drone':
        return const Color(0xFF0E7490);
      case 'background & studio':
        return const Color(0xFFBE185D);
      case 'grip & rigging':
        return const Color(0xFF475569);
      case 'monitor & recorder':
        return const Color(0xFF4F46E5);
      case 'penyimpanan':
        return const Color(0xFF0F766E);
      default:
        return AppTheme.inkSoft;
    }
  }
}

/// Bingkai foto produk dengan cadangan ikon kategori.
class _ProductImage extends StatelessWidget {
  final Product product;
  final BorderRadius radius;
  final double iconSize;

  const _ProductImage({
    required this.product,
    required this.radius,
    this.iconSize = 34,
  });

  @override
  Widget build(BuildContext context) {
    final fallbackColor = CategoryVisual.color(product.categoryName);
    final fallback = Center(
      child: Icon(
        CategoryVisual.icon(product.categoryName),
        size: iconSize,
        color: fallbackColor,
      ),
    );

    final imageUrl = product.imageUrl;

    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: fallbackColor.withValues(alpha: 0.08),
        child: imageUrl == null || imageUrl.isEmpty
            ? fallback
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// Label kecil stok: hijau bila ada, merah bila habis.
class _StockLabel extends StatelessWidget {
  final Product product;

  const _StockLabel({required this.product});

  @override
  Widget build(BuildContext context) {
    final available = product.available;
    final color = available ? AppTheme.successGreen : AppTheme.errorRed;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          available ? 'Stok ${product.stock}' : 'Stok habis',
          style: GoogleFonts.poppins(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Kartu produk untuk kisi katalog (gambar 4:3).
class ProductGridCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;

  const ProductGridCard({super.key, required this.product, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: AppTheme.line),
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: _ProductImage(
                  product: product,
                  radius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.titleCard,
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: Text(
                      Formatters.rupiah(product.pricePerDay),
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.price.copyWith(
                        color: AppTheme.accentStrong,
                      ),
                    ),
                  ),
                  Text(
                    '/hari',
                    style: AppTheme.caption,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              _StockLabel(product: product),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris produk untuk daftar (gambar 64×64).
class ProductRow extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  final Widget? trailing;

  const ProductRow({
    super.key,
    required this.product,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: AppTheme.line),
          ),
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: _ProductImage(
                  product: product,
                  radius: BorderRadius.circular(10),
                  iconSize: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.titleCard,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${Formatters.rupiah(product.pricePerDay)}/hari',
                      style: AppTheme.price.copyWith(
                        color: AppTheme.accentStrong,
                      ),
                    ),
                    const SizedBox(height: 3),
                    _StockLabel(product: product),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppTheme.muted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
