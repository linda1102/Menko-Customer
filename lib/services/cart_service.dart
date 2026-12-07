import 'package:flutter/material.dart';

class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  final List<Map<String, dynamic>> _items = [];

  List<Map<String, dynamic>> get items => _items;

  int get totalItems {
    return _items.fold(
      0,
      (total, item) =>
          total + ((item['quantity'] as num).toInt()),
    );
  }

  int get totalPrice {
    return _items.fold(
      0,
      (total, item) {
        final price = (item['price'] as num).toInt();
        final quantity = (item['quantity'] as num).toInt();

        return total + (price * quantity);
      },
    );
  }

  bool addProduct(
    Map<String, dynamic> product, {
    required int quantity,
    String? variant,
    String? note,
  }) {
    final productId = int.parse(product['id'].toString());
    final cleanNote = note?.trim() ?? '';

    final index = _items.indexWhere(
      (item) =>
          int.parse(item['id'].toString()) == productId,
    );

    if (index != -1) {
      final existing = _items[index];

      final existingVariant = existing['variant'];
      final existingNote = existing['note']?.toString() ?? '';

      if (existingVariant != variant ||
          existingNote != cleanNote) {
        return false;
      }

      existing['quantity'] =
          (existing['quantity'] as num).toInt() + quantity;
    } else {
      _items.add({
        ...product,
        'quantity': quantity,
        'variant': variant,
        'note': cleanNote.isEmpty ? null : cleanNote,
      });
    }

    notifyListeners();
    return true;
  }

  void increaseQuantity(int productId) {
    final index = _items.indexWhere(
      (item) =>
          int.parse(item['id'].toString()) == productId,
    );

    if (index != -1) {
      _items[index]['quantity'] =
          (_items[index]['quantity'] as num).toInt() + 1;

      notifyListeners();
    }
  }

  void decreaseQuantity(int productId) {
    final index = _items.indexWhere(
      (item) =>
          int.parse(item['id'].toString()) == productId,
    );

    if (index != -1) {
      final quantity =
          (_items[index]['quantity'] as num).toInt();

      if (quantity > 1) {
        _items[index]['quantity'] = quantity - 1;
      } else {
        _items.removeAt(index);
      }

      notifyListeners();
    }
  }

  void removeProduct(int productId) {
    _items.removeWhere(
      (item) =>
          int.parse(item['id'].toString()) == productId,
    );

    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
