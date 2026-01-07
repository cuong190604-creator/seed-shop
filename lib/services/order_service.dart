import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'; // Thêm dòng này để dùng debugPrint
import '../models/order_model.dart';

class OrderService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<bool> createOrder(OrderModel order) async {
    try {
      // 1. Lưu vào collection 'orders'
      await _db.collection('orders').doc(order.id).set(order.toMap());

      // 2. Xóa giỏ hàng của user sau khi đặt hàng thành công
      final cartItems = await _db
          .collection('users')
          .doc(order.userId)
          .collection('cart')
          .get();

      for (var doc in cartItems.docs) {
        await doc.reference.delete();
      }
      return true;
    } catch (e) {
      // debugPrint giờ đây đã hợp lệ vì có import foundation.dart
      debugPrint("Lỗi đặt hàng: $e");
      return false;
    }
  }
}
