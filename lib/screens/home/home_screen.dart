import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:animate_do/animate_do.dart';
import '../../services/firestore_service.dart';
import '../../models/seed.dart';
import 'seed_detail_screen.dart';
import 'home_logic.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int index) onChangeTab;
  const HomeScreen({super.key, required this.onChangeTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late HomeLogic logic;
  final user = FirebaseAuth.instance.currentUser;
  String selectedCategory = "Tất cả";

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    logic = HomeLogic(context);
  }

  void _showCoolSnackBar(BuildContext context, Seed seed) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        content: FadeInUp(
          duration: const Duration(milliseconds: 500),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: logic.primaryColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                )
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Đã thêm ${seed.name} vào giỏ hàng!",
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAF7),
      drawer: _buildDrawer(),
      appBar: _buildAppBar(),
      body: StreamBuilder<List<Seed>>(
        stream: FirestoreService().getSeeds(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final allSeeds = snapshot.data!;

          // --- PHẦN SỬA: TỰ ĐỘNG CO GIÃN THANH TRƯỢT ---
          if (allSeeds.isNotEmpty) {
            // 1. Tìm giá cao nhất thực tế trong Database
            double realMax = allSeeds
                .map((e) => e.price)
                .reduce((a, b) => a > b ? a : b)
                .toDouble();

            // 2. Cập nhật maxPrice: Co theo database nhưng chặn ở ngưỡng 500k
            logic.maxPrice = realMax > 500000.0 ? 500000.0 : realMax;

            // 3. Đồng bộ hóa nút kéo nếu chưa có sự can thiệp của người dùng
            if (logic.selectedMaxPrice > logic.maxPrice ||
                logic.selectedMaxPrice == 500000.0) {
              logic.selectedMaxPrice = logic.maxPrice;
            }
          }

          final dynamicCategories = [
            "Tất cả",
            ...allSeeds.map((e) => e.category).toSet()
          ];

          final filteredSeeds = allSeeds.where((seed) {
            final matchesCategory = selectedCategory == "Tất cả" ||
                seed.category == selectedCategory;
            final matchesSearch = seed.name
                .toLowerCase()
                .contains(logic.searchQuery.toLowerCase());
            final matchesPrice = seed.price >= logic.selectedMinPrice &&
                seed.price <= logic.selectedMaxPrice;
            return matchesCategory && matchesSearch && matchesPrice;
          }).toList();

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FadeInDown(child: _buildHeader()),
                _buildSearchAndFilter(dynamicCategories),
                if (logic.isFiltering || selectedCategory != "Tất cả") ...[
                  _buildBackToAllButton(),
                ],
                _buildDynamicCategorySelector(dynamicCategories),
                if (!logic.isFiltering && selectedCategory == "Tất cả") ...[
                  FadeIn(child: _buildPromotionBanner()),
                ],
                _buildSectionTitle(selectedCategory == "Tất cả"
                    ? "Sản phẩm dành cho bạn"
                    : "Danh mục: $selectedCategory"),
                _buildProductGrid(filteredSeeds),
                const SizedBox(height: 30),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- WIDGETS PHỤ TRỢ ---

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: Builder(
        builder: (context) => IconButton(
          icon: FadeInLeft(
            child: const Icon(Icons.notes_rounded,
                color: Colors.black87, size: 30),
          ),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      actions: const [
        // ĐÃ XÓA ICON CÁI CHUÔNG TẠI ĐÂY THEO YÊU CẦU
        SizedBox(width: 20),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Chào buổi sáng,",
              style: TextStyle(fontSize: 15, color: Colors.grey[600])),
          Text(user?.displayName ?? "Bạn Xanh 🌱",
              style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1B5E20))),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter(List<String> cats) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 55,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 15,
                      offset: const Offset(0, 5))
                ],
              ),
              child: TextField(
                controller: logic.searchController,
                onChanged: (v) => setState(() => logic.searchQuery = v),
                decoration: InputDecoration(
                  hintText: "Tìm hạt giống...",
                  prefixIcon:
                      Icon(Icons.search_rounded, color: logic.primaryColor),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          const SizedBox(width: 15),
          GestureDetector(
            onTap: () => logic.showFilterSheet(cats, selectedCategory,
                (newCat) => setState(() => selectedCategory = newCat),
                onApply: () => setState(() {})),
            child: Container(
              height: 55,
              width: 55,
              decoration: BoxDecoration(
                  color: logic.primaryColor,
                  borderRadius: BorderRadius.circular(20)),
              child: const Icon(Icons.tune_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackToAllButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      child: InkWell(
        onTap: () {
          setState(() {
            selectedCategory = "Tất cả";
            logic.resetPriceFilter();
          });
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.refresh_rounded, size: 18, color: logic.primaryColor),
            const SizedBox(width: 5),
            Text("Xóa tất cả bộ lọc",
                style: TextStyle(
                    color: logic.primaryColor, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildDynamicCategorySelector(List<String> categories) {
    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          bool isSelected = selectedCategory == categories[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: ChoiceChip(
              label: Text(categories[index]),
              selected: isSelected,
              onSelected: (val) {
                if (val) setState(() => selectedCategory = categories[index]);
              },
              selectedColor: logic.primaryColor,
              labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
              showCheckmark: false,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPromotionBanner() {
    final List<String> banners = [
      'assets/seeds/banner_1.jpg',
      'assets/seeds/banner_2.jpg',
      'assets/seeds/banner_3.png'
    ];
    return CarouselSlider(
      options: CarouselOptions(
          height: 160,
          autoPlay: true,
          enlargeCenterPage: true,
          viewportFraction: 0.85),
      items: banners
          .map((path) => Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  image: DecorationImage(
                      image: AssetImage(path), fit: BoxFit.cover),
                ),
              ))
          .toList(),
    );
  }

  Widget _buildProductGrid(List<Seed> seeds) {
    if (seeds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(50),
          child: Column(children: [
            Icon(Icons.eco_outlined,
                size: 50, color: Colors.grey.withValues(alpha: 0.4)),
            const Text("Không tìm thấy kết quả 🌱",
                style: TextStyle(color: Colors.grey))
          ]),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 15,
          mainAxisSpacing: 15),
      itemCount: seeds.length,
      itemBuilder: (_, i) => FadeInUp(
        delay: Duration(milliseconds: i * 50),
        child: _buildSeedCard(seeds[i]),
      ),
    );
  }

  Widget _buildSeedCard(Seed seed) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => SeedDetailScreen(seed: seed)));
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 15,
                offset: const Offset(0, 8))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(25)),
                      child: Hero(
                          tag: 'seed_${seed.id}',
                          child: Image.asset("assets/${seed.imageAsset}",
                              fit: BoxFit.cover)),
                    ),
                  ),
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: () async {
                        await logic.addToCart(seed);
                        if (mounted) _showCoolSnackBar(context, seed);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFFFE0B2).withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFF9800)
                                  .withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            )
                          ],
                        ),
                        child: const Icon(
                          Icons.shopping_bag_outlined,
                          size: 20,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(seed.name,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(
                      NumberFormat.currency(locale: 'vi_VN', symbol: '₫')
                          .format(seed.price),
                      style: TextStyle(
                          color: logic.primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 10),
      child: Text(title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
              topRight: Radius.circular(30), bottomRight: Radius.circular(30))),
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(color: logic.primaryColor),
            currentAccountPicture: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.person, size: 40)),
            accountName: Text(user?.displayName ?? "Khách hàng"),
            accountEmail: Text(user?.email ?? "green@shop.com"),
          ),
          ListTile(
              leading: const Icon(Icons.person_outline_rounded),
              title: const Text("Hồ sơ cá nhân"),
              onTap: () {
                Navigator.pop(context);
                widget.onChangeTab(3);
              }),
          ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title: const Text("Giỏ hàng"),
              onTap: () {
                Navigator.pop(context);
                widget.onChangeTab(1);
              }),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text("Đăng xuất",
                style:
                    TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/', (route) => false);
              }
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
