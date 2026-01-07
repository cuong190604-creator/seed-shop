import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/seed.dart';

class HomeLogic {
  final BuildContext context;
  final TextEditingController searchController = TextEditingController();
  String searchQuery = "";
  final Color primaryColor = const Color(0xFF1B5E20);

  double minPrice = 0.0;
  double maxPrice = 500000.0;
  double selectedMinPrice = 0.0;
  double selectedMaxPrice = 500000.0;

  HomeLogic(this.context);

  Future<void> addToCart(Seed seed) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final cartRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .doc(seed.id);

      final doc = await cartRef.get();

      if (doc.exists) {
        await cartRef.update({
          'quantity': FieldValue.increment(1),
        });
      } else {
        await cartRef.set({
          'id': seed.id,
          'name': seed.name,
          'price': seed.price,
          'imageAsset': seed.imageAsset,
          'quantity': 1,
          'addedAt': Timestamp.now(),
        });
      }
    } catch (e) {
      debugPrint("Lỗi Firestore: $e");
    }
  }

  bool get isFiltering =>
      searchQuery.isNotEmpty ||
      selectedMinPrice > minPrice ||
      selectedMaxPrice < maxPrice;

  void resetPriceFilter() {
    selectedMinPrice = minPrice;
    selectedMaxPrice = maxPrice;
    searchQuery = "";
    searchController.clear();
  }

  void showFilterSheet(
    List<String> categories,
    String currentCategory,
    Function(String) onCategorySelected, {
    required VoidCallback onApply,
  }) {
    double tempMin = selectedMinPrice;
    double tempMax = selectedMaxPrice;
    String tempCat = currentCategory;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 12,
            bottom: MediaQuery.of(context).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3), // ĐÃ CẬP NHẬT
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text("Bộ lọc sản phẩm",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 25),
              const Text("Danh mục",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: categories.map((cat) {
                  final isSelected = cat == tempCat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) => setState(() => tempCat = cat),
                    selectedColor: primaryColor,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Khoảng giá",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(
                    "${NumberFormat.decimalPattern().format(tempMin.toInt())}đ - ${NumberFormat.decimalPattern().format(tempMax.toInt())}đ",
                    style: TextStyle(
                        color: primaryColor, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              RangeSlider(
                min: minPrice,
                max: maxPrice,
                divisions: 100,
                values: RangeValues(tempMin, tempMax),
                activeColor: primaryColor,
                inactiveColor:
                    primaryColor.withValues(alpha: 0.1), // ĐÃ CẬP NHẬT
                onChanged: (values) {
                  setState(() {
                    tempMin = values.start;
                    tempMax = values.end;
                  });
                },
              ),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: () {
                        setState(() {
                          tempMin = minPrice;
                          tempMax = maxPrice;
                          tempCat = "Tất cả";
                        });
                      },
                      child: const Text("Đặt lại"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: () {
                        selectedMinPrice = tempMin;
                        selectedMaxPrice = tempMax;
                        onCategorySelected(tempCat);
                        onApply();
                        Navigator.pop(context);
                      },
                      child: const Text("Áp dụng"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
