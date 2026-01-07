class Seed {
  final String id;
  final String name;
  final String imageAsset;
  final int price;
  final String desc; // Đổi từ description -> desc để khớp với SeedDetailScreen
  final String category;
  final int stock; // <--- THÊM DÒNG NÀY (Sửa lỗi getter 'stock')

  Seed({
    required this.id,
    required this.name,
    required this.imageAsset,
    required this.price,
    required this.desc,
    required this.category,
    required this.stock, // <--- THÊM DÒNG NÀY vào Constructor
  });

  // Chuyển dữ liệu từ Firestore về Object
  factory Seed.fromMap(Map<String, dynamic> data, String documentId) {
    return Seed(
      id: documentId,
      name: data['name'] ?? '',
      imageAsset: data['imageAsset'] ?? 'default.png',
      price: data['price'] ?? 0,
      // Lấy dữ liệu an toàn: nếu trên firebase lưu là 'description' hay 'desc' đều nhận được
      desc: data['description'] ?? data['desc'] ?? '',
      category: data['category'] ?? 'Khác',
      stock:
          data['stock'] ?? 0, // <--- THÊM DÒNG NÀY (Mặc định là 0 nếu không có)
    );
  }
}
