import '../services/image_url.dart';

class Product {
  final int id;
  final String name;
  final String? description;
  final double pricePerDay;
  final String? imageUrl;
  final String categoryName;
  final int stock;

  const Product({
    required this.id,
    required this.name,
    this.description,
    required this.pricePerDay,
    this.imageUrl,
    required this.categoryName,
    required this.stock,
  });

  bool get available => stock > 0;

  String get formattedPrice {
    final value = pricePerDay.round();
    final digits = value.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      final positionFromEnd = digits.length - i;

      buffer.write(digits[i]);

      if (positionFromEnd > 1 &&
          positionFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }

    return 'Rp $buffer';
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['harga_sewa'];

    double price;

    if (rawPrice is num) {
      price = rawPrice.toDouble();
    } else {
      price = double.tryParse(
            rawPrice?.toString() ?? '0',
          ) ??
          0;
    }

    final rawStock = json['stok'];

    int stock;

    if (rawStock is num) {
      stock = rawStock.toInt();
    } else {
      stock = int.tryParse(
            rawStock?.toString() ?? '0',
          ) ??
          0;
    }

    return Product(
      id: json['id_product'] is num
          ? (json['id_product'] as num).toInt()
          : int.tryParse(
                json['id_product']?.toString() ?? '',
              ) ??
              0,
      name: json['nama_product']?.toString() ?? '-',
      description: json['deskripsi']?.toString(),
      pricePerDay: price,
      imageUrl: resolveImageUrl(json['foto_product']?.toString()),
      categoryName:
          json['nama_category']?.toString() ?? 'Lainnya',
      stock: stock,
    );
  }
}