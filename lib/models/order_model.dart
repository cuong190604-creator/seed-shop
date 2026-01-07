import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String id;
  final String userId;
  final List<Map<String, dynamic>> items;
  final double totalAmount;
  final String address;
  final String phone;
  final String status;
  final DateTime createdAt;

  OrderModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.totalAmount,
    required this.address,
    required this.phone,
    this.status = "Chờ xác nhận",
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'orderId': id,
      'userId': userId,
      'items': items,
      'totalAmount': totalAmount,
      'address': address,
      'phone': phone,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
