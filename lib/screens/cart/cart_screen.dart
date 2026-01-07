import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:animate_do/animate_do.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  // 1. Hàm cập nhật số lượng trực tiếp trên Firebase
  Future<void> _updateQuantity(String docId, int delta) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cart')
        .doc(docId);

    if (delta == -1) {
      final doc = await docRef.get();
      if (doc.exists && (doc.data()?['quantity'] ?? 1) <= 1) {
        await docRef.delete();
        return;
      }
    }
    await docRef.update({'quantity': FieldValue.increment(delta)});
  }

  // 2. Hàm xóa sản phẩm khỏi giỏ hàng
  Future<void> _removeItem(String docId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('cart')
        .doc(docId)
        .delete();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF7),
      appBar: AppBar(
        title: const Text("Giỏ hàng của bạn",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('cart')
            .orderBy('addedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_basket_outlined,
                      size: 80,
                      // SỬA: Dùng withValues thay cho withOpacity
                      color: Colors.grey.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  const Text("Giỏ hàng đang trống 🌱",
                      style: TextStyle(fontSize: 18, color: Colors.grey)),
                ],
              ),
            );
          }

          final cartItemsDocs = snapshot.data!.docs;

          double total = 0;
          List<Map<String, dynamic>> itemsData = [];

          for (var doc in cartItemsDocs) {
            final data = doc.data() as Map<String, dynamic>;
            final price = (data['price'] as num).toDouble();
            final qty = (data['quantity'] as num).toInt();
            total += (price * qty);

            itemsData.add({
              'id': doc.id,
              'name': data['name'],
              'price': price,
              'quantity': qty,
              'imageAsset': data['imageAsset'],
            });
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cartItemsDocs.length,
                  itemBuilder: (ctx, i) {
                    var item = cartItemsDocs[i];
                    String docId = item.id;

                    return FadeInRight(
                      delay: Duration(milliseconds: i * 50),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(
                                // SỬA: Dùng withValues
                                color: Colors.grey.withValues(alpha: 0.1))),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: Image.asset(
                                  "assets/${item['imageAsset']}",
                                  width: 90,
                                  height: 90,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item['name'],
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text(
                                      NumberFormat.currency(
                                              locale: 'vi_VN', symbol: '₫')
                                          .format(item['price']),
                                      style: const TextStyle(
                                          color: Color(0xFF1B5E20),
                                          fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        _iconBtn(Icons.remove,
                                            () => _updateQuantity(docId, -1)),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 15),
                                          child: Text("${item['quantity']}",
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16)),
                                        ),
                                        _iconBtn(Icons.add,
                                            () => _updateQuantity(docId, 1),
                                            isAdd: true),
                                      ],
                                    )
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.redAccent),
                                onPressed: () => _removeItem(docId),
                              )
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              _buildBottomSummary(context, total, itemsData),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBottomSummary(
      BuildContext context, double total, List<Map<String, dynamic>> items) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
              // SỬA: Dùng withValues
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -2))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Tổng thanh toán",
                  style: TextStyle(fontSize: 16, color: Colors.grey)),
              Text(
                NumberFormat.currency(locale: 'vi_VN', symbol: '₫')
                    .format(total),
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1B5E20),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18))),
              onPressed: () {
                // Điều hướng sang màn hình thanh toán và truyền dữ liệu
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CheckoutScreen(
                      totalAmount: total,
                      cartItems: items,
                    ),
                  ),
                );
              },
              child: const Text("THANH TOÁN NGAY",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, {bool isAdd = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isAdd
              ? const Color(0xFFFFE0B2)
              // SỬA: Loại bỏ các cách dùng opacity cũ
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            size: 18, color: isAdd ? const Color(0xFFE65100) : Colors.black54),
      ),
    );
  }
}
