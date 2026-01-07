import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../home/home_screen.dart';
import '../cart/cart_screen.dart';
import '../profile/profile_screen.dart';

class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  int _selectedIndex = 0;

  void _changeTab(int index) {
    setState(() => _selectedIndex = index);
  }

  late final List<Widget> _screens = [
    HomeScreen(onChangeTab: _changeTab),
    const CartScreen(),
    const Center(
      child: Text(
        "Thông báo",
        style: TextStyle(fontSize: 20, color: Colors.grey),
      ),
    ),
    const ProfileScreen(),
  ];

  final List<Map<String, dynamic>> _navItems = const [
    {'icon': Icons.home_rounded, 'label': 'Home', 'color': Color(0xFF4CAF50)},
    {
      'icon': Icons.shopping_cart_rounded,
      'label': 'Cart',
      'color': Color(0xFFFF6F00)
    },
    {
      'icon': Icons.notifications_rounded,
      'label': 'Notify',
      'color': Color(0xFF2196F3)
    },
    {
      'icon': Icons.person_rounded,
      'label': 'Profile',
      'color': Color(0xFFE91E63)
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                _navItems.length,
                (index) => _buildNavItem(index),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index) {
    final isSelected = _selectedIndex == index;
    final item = _navItems[index];

    Widget icon = Icon(
      item['icon'],
      color: isSelected ? item['color'] : Colors.white60,
      size: 24,
    );

    return GestureDetector(
      onTap: () => _changeTab(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 16 : 10,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? (item['color'] as Color).withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          children: [
            if (item['label'] == 'Cart') _buildCartBadge(icon) else icon,
            if (isSelected) ...[
              const SizedBox(width: 8),
              Text(
                item['label'],
                style: TextStyle(
                  color: item['color'],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  // HÀM ĐÃ SỬA: TÍNH TỔNG QUANTITY THAY VÌ ĐẾM DOCS
  Widget _buildCartBadge(Widget icon) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return icon;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .snapshots(),
      builder: (context, snapshot) {
        int totalItems = 0;

        if (snapshot.hasData) {
          // Duyệt qua từng sản phẩm trong giỏ và cộng dồn số lượng
          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            // Lấy quantity, ép kiểu num đề phòng lỗi dữ liệu rồi cộng vào tổng
            totalItems += (data['quantity'] as num? ?? 0).toInt();
          }
        }

        if (totalItems == 0) return icon;

        return Badge(
          label: Text(
            totalItems > 99 ? '99+' : totalItems.toString(),
            style: const TextStyle(
                fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.red,
          child: icon,
        );
      },
    );
  }
}
