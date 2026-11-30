import 'package:flutter/foundation.dart';
import '../models/product_model.dart';

class CartItem {
  final Product product;
  int quantity;

  CartItem({
    required this.product,
    this.quantity = 1,
  });
}

class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  final List<CartItem> _items = [];
  String? _branchId;

  List<CartItem> get items => List.unmodifiable(_items);

  int get totalItems =>
      _items.fold(0, (total, item) => total + item.quantity);

  double get totalPrice => _items.fold(
        0,
        (total, item) =>
            total + item.product.pricePerDay * item.quantity,
      );

  bool get isEmpty => _items.isEmpty;

  void addProduct(
    Product product,
    String branchId, {
    int quantity = 1,
  }) {
    if (_branchId != null && _branchId != branchId) {
      _items.clear();
    }

    _branchId = branchId;

    final index = _items.indexWhere(
      (item) => item.product.id == product.id,
    );

    if (index >= 0) {
      final newQuantity = _items[index].quantity + quantity;

      _items[index].quantity = newQuantity > product.stock
          ? product.stock
          : newQuantity;
    } else {
      _items.add(
        CartItem(
          product: product,
          quantity: quantity > product.stock
              ? product.stock
              : quantity,
        ),
      );
    }

    notifyListeners();
  }

  void increase(int productId) {
    final index = _items.indexWhere(
      (item) => item.product.id == productId,
    );

    if (index == -1) return;

    final item = _items[index];

    if (item.quantity < item.product.stock) {
      item.quantity++;
      notifyListeners();
    }
  }

  void decrease(int productId) {
    final index = _items.indexWhere(
      (item) => item.product.id == productId,
    );

    if (index == -1) return;

    if (_items[index].quantity > 1) {
      _items[index].quantity--;
    } else {
      _items.removeAt(index);
    }

    if (_items.isEmpty) {
      _branchId = null;
    }

    notifyListeners();
  }

  void remove(int productId) {
    _items.removeWhere(
      (item) => item.product.id == productId,
    );

    if (_items.isEmpty) {
      _branchId = null;
    }

    notifyListeners();
  }

  void clear() {
    _items.clear();
    _branchId = null;
    notifyListeners();
  }
}