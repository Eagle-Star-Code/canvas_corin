import 'package:flutter/material.dart';

class OrderProvider extends ChangeNotifier {
  final List<Map<String, dynamic>> _orderItems = [];

  List<Map<String, dynamic>> get orderItems => _orderItems;

  void addItem(Map<String, dynamic> item) {
    _orderItems.add(item);
    notifyListeners();
  }

  void removeItem(int index) {
    _orderItems.removeAt(index);
    notifyListeners();
  }

  void updateItem(int index, Map<String, dynamic> updatedFields) {
    _orderItems[index] = {
      ..._orderItems[index],
      ...updatedFields,
    };
    notifyListeners();
  }

  double get total {
    return _orderItems.fold<double>(0, (sum, item) {
      final qty = (item["qty"] ?? 0).toDouble();
      final harga = (item["harga"] ?? 0).toDouble();
      final discNom = (item["discnom"] ?? 0).toDouble();
      final discPct = (item["disc1"] ?? 0).toDouble();
      final subtotal =
          (qty * harga) - discNom - ((qty * harga * discPct) / 100);
      return sum + subtotal;
    });
  }

  void clear() {
    _orderItems.clear();
    notifyListeners();
  }
}
