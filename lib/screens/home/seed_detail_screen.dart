import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/seed.dart';

class SeedDetailScreen extends StatefulWidget {
  final Seed seed;
  const SeedDetailScreen({super.key, required this.seed});

  @override
  State<SeedDetailScreen> createState() => _SeedDetailScreenState();
}

class _SeedDetailScreenState extends State<SeedDetailScreen> {
  int quantity = 1;

  // Hàm xử lý thêm vào giỏ hàng trên Firebase
  Future<void> _addToCart() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .doc(widget.seed.id);

      final doc = await cartRef.get();

      if (doc.exists) {
        // Cập nhật số lượng nếu đã có
        await cartRef.update({
          'quantity': FieldValue.increment(quantity),
        });
      } else {
        // Thêm mới nếu chưa có - ÉP KIỂU DOUBLE TẠI ĐÂY
        await cartRef.set({
          'id': widget.seed.id,
          'name': widget.seed.name,
          'price': widget.seed.price
              .toDouble(), // Fix lỗi "int can't be assigned to double"
          'imageAsset': widget.seed.imageAsset,
          'quantity': quantity,
          'addedAt': Timestamp.now(),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1B5E20),
            behavior: SnackBarBehavior.floating,
            content:
                Text("Đã thêm $quantity ${widget.seed.name} vào giỏ hàng!"),
          ),
        );
      }
    } catch (e) {
      debugPrint("Lỗi thêm vào giỏ: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Hero(
              tag: 'seed_${widget.seed.id}',
              child: Image.asset(
                "assets/${widget.seed.imageAsset}",
                height: 400,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Container(
              transform: Matrix4.translationValues(0, -30, 0),
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(widget.seed.name.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.bold)),
                      ),
                      _buildQuantityPicker(),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    NumberFormat.currency(locale: 'vi_VN', symbol: '₫')
                        .format(widget.seed.price),
                    style: const TextStyle(
                        fontSize: 20,
                        color: Colors.green,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  const Text("Mô tả",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(widget.seed.desc,
                      style: const TextStyle(color: Colors.grey, height: 1.5)),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomSheet: _buildBottomBar(),
    );
  }

  Widget _buildQuantityPicker() {
    return Container(
      decoration: BoxDecoration(
          color: Colors.grey[200], borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          IconButton(
              onPressed: () => setState(() => quantity > 1 ? quantity-- : null),
              icon: const Icon(Icons.remove)),
          Text("$quantity",
              style: const TextStyle(fontWeight: FontWeight.bold)),
          IconButton(
              onPressed: () => setState(() => quantity++),
              icon: const Icon(Icons.add)),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.black12))),
      child: Row(
        children: [
          Text(
              "Tổng: ${NumberFormat.currency(locale: 'vi_VN', symbol: '₫').format(widget.seed.price * quantity)}",
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(width: 20),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _addToCart,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30)),
              ),
              icon: const Icon(Icons.shopping_bag_outlined),
              label: const Text("Thêm vào giỏ"),
            ),
          ),
        ],
      ),
    );
  }
}
