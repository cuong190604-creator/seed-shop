import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/seed.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Lấy danh sách sản phẩm realtime
  Stream<List<Seed>> getSeeds() {
    return _db.collection('seeds').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => Seed.fromMap(doc.data(), doc.id)).toList());
  }

  // Lưu thông tin User khi đăng ký thành công
  // [CẬP NHẬT] Thêm tham số tùy chọn {String address = ""}
  Future<void> saveUserToFirestore(String uid, String email, String name,
      {String address = ""}) async {
    await _db.collection('users').doc(uid).set({
      'uid': uid, // (Nên lưu thêm uid vào trong document để dễ query sau này)
      'email': email,
      'name': name,
      'address': address, // [CẬP NHẬT] Lưu địa chỉ vào đây
      'role': 'user',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
