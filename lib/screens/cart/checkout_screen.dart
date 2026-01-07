import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/order_model.dart';
import '../../services/order_service.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final double totalAmount;
  final List<Map<String, dynamic>> cartItems;

  const CheckoutScreen(
      {super.key, required this.totalAmount, required this.cartItems});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final Color primaryColor = const Color(0xFF1B5E20);
  bool isProcessing = false;

  Future<DocumentSnapshot> _getUserInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    return await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .get();
  }

  void _confirmOrder(String address, String phone) async {
    setState(() => isProcessing = true);

    final user = FirebaseAuth.instance.currentUser;
    final orderId = "ORD${DateTime.now().millisecondsSinceEpoch}";

    final newOrder = OrderModel(
      id: orderId,
      userId: user!.uid,
      items: widget.cartItems,
      totalAmount: widget.totalAmount,
      address: address,
      phone: phone,
      createdAt: DateTime.now(),
    );

    bool success = await OrderService().createOrder(newOrder);

    if (mounted) {
      setState(() => isProcessing = false);
      if (success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const OrderSuccessScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Lỗi hệ thống, vui lòng thử lại!")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF7),
      appBar: AppBar(
        title: const Text("Xác nhận đơn hàng",
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: _getUserInfo(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(child: CircularProgressIndicator());

          final data = snapshot.data?.data() as Map<String, dynamic>?;
          final String address = data?['address'] ?? "Chưa cập nhật địa chỉ";
          final String phone = data?['phone'] ?? "Chưa cập nhật SĐT";

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _buildSectionTitle("Thông tin giao hàng"),
                    const SizedBox(height: 12),
                    _buildInfoCard(address, phone),
                    const SizedBox(height: 25),
                    _buildSectionTitle("Sản phẩm đã chọn"),
                    const SizedBox(height: 12),
                    ...widget.cartItems.map((item) => _buildProductItem(item)),
                  ],
                ),
              ),
              _buildBottomBar(address, phone),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Text(title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold));

  Widget _buildInfoCard(String address, String phone) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)
        ],
      ),
      child: Column(
        children: [
          _infoRow(Icons.person, "Người nhận",
              FirebaseAuth.instance.currentUser?.displayName ?? "Khách hàng"),
          const Divider(height: 24),
          _infoRow(Icons.phone, "Số điện thoại", phone),
          const Divider(height: 24),
          _infoRow(Icons.location_on, "Địa chỉ nhận", address),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: primaryColor, size: 20),
        const SizedBox(width: 15),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ])),
      ],
    );
  }

  Widget _buildProductItem(Map<String, dynamic> item) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset("assets/${item['imageAsset']}",
              width: 50, height: 50, fit: BoxFit.cover)),
      title: Text(item['name']),
      trailing: Text(
          "${NumberFormat.decimalPattern().format(item['price'])}đ x${item['quantity']}"),
    );
  }

  Widget _buildBottomBar(String address, String phone) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -2))
          ]),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text("Tổng cộng",
                style: TextStyle(fontSize: 16, color: Colors.grey)),
            Text("${NumberFormat.decimalPattern().format(widget.totalAmount)}đ",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryColor)),
          ]),
          const SizedBox(height: 20),
          SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed:
                    isProcessing ? null : () => _confirmOrder(address, phone),
                style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15))),
                child: isProcessing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("XÁC NHẬN ĐẶT HÀNG",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
              )),
        ],
      ),
    );
  }
}
