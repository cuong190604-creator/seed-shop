import 'package:flutter/material.dart';
import '../models/seed.dart';

class CartItem {
  final String id;
  final Seed seed;
  final int quantity;

  CartItem({
    required this.id,
    required this.seed,
    required this.quantity,
  });
}

class CartProvider with ChangeNotifier {
  final Map<String, CartItem> _items = {};

  Map<String, CartItem> get items => {..._items};

  int get itemCount => _items.length;

  double get totalAmount {
    var total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.seed.price * cartItem.quantity;
    });
    return total;
  }

  /// --- Thêm sản phẩm vào giỏ ---
  void addItem(Seed seed, [int quantity = 1]) {
    if (_items.containsKey(seed.id)) {
      _items.update(
        seed.id,
        (existingItem) => CartItem(
          id: existingItem.id,
          seed: existingItem.seed,
          quantity: existingItem.quantity + quantity,
        ),
      );
    } else {
      _items.putIfAbsent(
        seed.id,
        () => CartItem(
          id: DateTime.now().toString(),
          seed: seed,
          quantity: quantity,
        ),
      );
    }
    notifyListeners();
  }

  /// --- Giảm số lượng 1 sản phẩm ---
  void removeSingleItem(String seedId) {
    if (!_items.containsKey(seedId)) return;

    if (_items[seedId]!.quantity > 1) {
      _items.update(
        seedId,
        (existingItem) => CartItem(
          id: existingItem.id,
          seed: existingItem.seed,
          quantity: existingItem.quantity - 1,
        ),
      );
    } else {
      _items.remove(seedId);
    }
    notifyListeners();
  }

  /// --- Xóa sản phẩm khỏi giỏ ---
  void removeItem(String seedId) {
    _items.remove(seedId);
    notifyListeners();
  }

  /// --- Xóa sạch giỏ ---
  void clear() {
    _items.clear();
    notifyListeners();
  }

  /// --- LẤY SỐ LƯỢNG SẢN PHẨM TRONG GIỎ ---
  int getQuantity(String seedId) {
    if (_items.containsKey(seedId)) {
      return _items[seedId]!.quantity;
    }
    return 0;
  }
}
