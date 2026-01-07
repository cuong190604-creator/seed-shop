import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class UserService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // ĐỊNH NGHĨA HÀM saveUser Ở ĐÂY để AuthService gọi được
  Future<void> saveUser(UserModel user) async {
    await _db.collection('users').doc(user.uid).set(user.toMap());
  }

  // Lấy stream dữ liệu của user hiện tại (Dùng cho ProfileScreen)
  Stream<DocumentSnapshot> getUserStream() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception("User chưa đăng nhập");
    return _db.collection('users').doc(uid).snapshots();
  }

  // Cập nhật thông tin profile
  Future<void> updateProfile(
      {required String fullName, required String phone}) async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _db.collection('users').doc(uid).update({
        'fullName': fullName,
        'phone': phone,
      });
    }
  }
}
