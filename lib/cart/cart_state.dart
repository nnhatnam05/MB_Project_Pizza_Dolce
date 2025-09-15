import 'package:flutter/foundation.dart';
import '../foods/food_models.dart';
import '../orders/order_models.dart';

class CartItem {
  final Food food;
  int quantity;
  CartItem({required this.food, required this.quantity});
}

class CartState extends ValueNotifier<List<CartItem>> {
  CartState() : super([]);

  void add(Food food, {int qty = 1}) {
    final idx = value.indexWhere((e) => e.food.id == food.id);
    if (idx >= 0) {
      value[idx].quantity += qty;
    } else {
      value = [...value, CartItem(food: food, quantity: qty)];
    }
    notifyListeners();
  }

  void remove(int foodId) {
    value = value.where((e) => e.food.id != foodId).toList();
    notifyListeners();
  }

  void setQty(int foodId, int qty) {
    final idx = value.indexWhere((e) => e.food.id == foodId);
    if (idx >= 0) {
      value[idx].quantity = qty.clamp(1, 999);
      notifyListeners();
    }
  }

  double get subtotal => value.fold(0.0, (sum, e) => sum + e.food.price * e.quantity);

  int get itemCount => value.fold(0, (sum, e) => sum + e.quantity);

  List<FoodOrderItemDTO> toOrderItems() => value
      .map((e) => FoodOrderItemDTO(id: e.food.id, quantity: e.quantity))
      .toList();

  void clear() {
    value = [];
    notifyListeners();
  }
}

final cartState = CartState(); 