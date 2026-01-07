import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- MODELS ĐỊA CHỈ (GIỮ NGUYÊN) ---
class Province {
  final int code;
  final String name;
  Province({required this.code, required this.name});
  factory Province.fromJson(Map<String, dynamic> json) =>
      Province(code: json['code'], name: json['name']);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Province &&
          runtimeType == other.runtimeType &&
          code == other.code;
  @override
  int get hashCode => code.hashCode;
}

class District {
  final int code;
  final String name;
  District({required this.code, required this.name});
  factory District.fromJson(Map<String, dynamic> json) =>
      District(code: json['code'], name: json['name']);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is District &&
          runtimeType == other.runtimeType &&
          code == other.code;
  @override
  int get hashCode => code.hashCode;
}

class Ward {
  final int code;
  final String name;
  Ward({required this.code, required this.name});
  factory Ward.fromJson(Map<String, dynamic> json) =>
      Ward(code: json['code'], name: json['name']);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Ward && runtimeType == other.runtimeType && code == other.code;
  @override
  int get hashCode => code.hashCode;
}

// --------------------------------

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // --- MÀU SẮC GIAO DIỆN ---
  final Color _darkHeaderColor = const Color(0xFF1E1E1E); // Màu nền thanh Nav
  final Color _accentColor = const Color(0xFFE91E63); // Màu hồng tím

  // Controllers
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();

  // Firebase
  final User? currentUser = FirebaseAuth.instance.currentUser;

  // Dữ liệu API
  List<Province> _provinces = [];
  List<District> _districts = [];
  List<Ward> _wards = [];

  Province? _selectedProvince;
  District? _selectedDistrict;
  Ward? _selectedWard;

  // State
  bool _isInitialized = false;
  bool _isLoading = false;
  bool _isEditingAddress = false;

  @override
  void initState() {
    super.initState();
    _fetchProvinces();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _streetCtrl.dispose();
    super.dispose();
  }

  // --- API FUNCTIONS ---
  Future<void> _fetchProvinces() async {
    try {
      final response =
          await http.get(Uri.parse('https://provinces.open-api.vn/api/p/'));
      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _provinces = data.map((json) => Province.fromJson(json)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải tỉnh: $e");
    }
  }

  Future<void> _fetchDistricts(int code) async {
    try {
      final response = await http
          .get(Uri.parse('https://provinces.open-api.vn/api/p/$code?depth=2'));
      if (response.statusCode == 200) {
        var data = json.decode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _districts = (data['districts'] as List)
                .map((json) => District.fromJson(json))
                .toList();
            _selectedDistrict = null;
            _wards = [];
            _selectedWard = null;
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải huyện: $e");
    }
  }

  Future<void> _fetchWards(int code) async {
    try {
      final response = await http
          .get(Uri.parse('https://provinces.open-api.vn/api/d/$code?depth=2'));
      if (response.statusCode == 200) {
        var data = json.decode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _wards = (data['wards'] as List)
                .map((json) => Ward.fromJson(json))
                .toList();
            _selectedWard = null;
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi tải xã: $e");
    }
  }

  // --- UPDATE PROFILE FUNCTION ---
  Future<void> _updateProfile() async {
    setState(() => _isLoading = true);
    try {
      Map<String, dynamic> updateData = {
        'fullName': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
      };

      if (_isEditingAddress) {
        if (_selectedProvince != null &&
            _selectedDistrict != null &&
            _selectedWard != null &&
            _streetCtrl.text.isNotEmpty) {
          String newAddress =
              "${_streetCtrl.text.trim()}, ${_selectedWard!.name}, ${_selectedDistrict!.name}, ${_selectedProvince!.name}";
          updateData['address'] = newAddress;
        } else {
          if (!mounted) {
            return;
          }
          _showSnackBar("Vui lòng nhập đầy đủ địa chỉ mới!", isError: true);
          setState(() => _isLoading = false);
          return;
        }
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .update(updateData);

      if (!mounted) {
        return;
      }
      _showSnackBar("Cập nhật thông tin thành công!");
      setState(() {
        _isEditingAddress = false;
      });
    } catch (e) {
      _showSnackBar("Lỗi: $e", isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --- DIALOGS ---
  void _showChangePasswordDialog(BuildContext context) {
    final oldPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isDialogLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text("Đổi Mật Khẩu"),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: oldPassCtrl,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: "Mật khẩu hiện tại"),
                    validator: (v) =>
                        v!.isEmpty ? "Cần nhập mật khẩu cũ" : null,
                  ),
                  TextFormField(
                    controller: newPassCtrl,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: "Mật khẩu mới"),
                    validator: (v) =>
                        v!.length < 6 ? "Tối thiểu 6 ký tự" : null,
                  ),
                  TextFormField(
                    controller: confirmPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: "Nhập lại mật khẩu mới"),
                    validator: (v) =>
                        v != newPassCtrl.text ? "Mật khẩu không khớp" : null,
                  ),
                  if (isDialogLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(),
                    )
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    isDialogLoading ? null : () => Navigator.pop(context),
                child: const Text("Hủy", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                onPressed: isDialogLoading
                    ? null
                    : () async {
                        if (formKey.currentState!.validate()) {
                          setState(() => isDialogLoading = true);
                          try {
                            AuthCredential credential =
                                EmailAuthProvider.credential(
                                    email: currentUser!.email!,
                                    password: oldPassCtrl.text);
                            await currentUser!
                                .reauthenticateWithCredential(credential);
                            await currentUser!.updatePassword(newPassCtrl.text);

                            if (context.mounted) {
                              Navigator.pop(context);
                              _showSnackBar("Đổi mật khẩu thành công!");
                            }
                          } on FirebaseAuthException catch (e) {
                            String msg = "Lỗi đổi mật khẩu";
                            if (e.code == 'wrong-password') {
                              msg = "Mật khẩu cũ không đúng";
                            }
                            if (e.code == 'weak-password') {
                              msg = "Mật khẩu quá yếu";
                            }
                            _showSnackBar(msg, isError: true);
                          } catch (e) {
                            _showSnackBar("Lỗi: $e", isError: true);
                          } finally {
                            if (context.mounted) {
                              setState(() => isDialogLoading = false);
                            }
                          }
                        }
                      },
                child: const Text("Lưu"),
              ),
            ],
          );
        });
      },
    );
  }

  void _showChangeEmailDialog(BuildContext context) {
    final passwordCtrl = TextEditingController();
    final newEmailCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isDialogLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text("Đổi Email"),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Một email xác thực sẽ được gửi đến địa chỉ mới. Bạn cần bấm vào link trong email đó để hoàn tất thay đổi.",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passwordCtrl,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: "Mật khẩu xác nhận"),
                    validator: (v) => v!.isEmpty ? "Cần nhập mật khẩu" : null,
                  ),
                  TextFormField(
                    controller: newEmailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: "Email mới"),
                    validator: (v) =>
                        (!v!.contains("@")) ? "Email không hợp lệ" : null,
                  ),
                  if (isDialogLoading)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: LinearProgressIndicator(),
                    )
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    isDialogLoading ? null : () => Navigator.pop(context),
                child: const Text("Hủy", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                onPressed: isDialogLoading
                    ? null
                    : () async {
                        if (formKey.currentState!.validate()) {
                          setState(() => isDialogLoading = true);
                          try {
                            AuthCredential credential =
                                EmailAuthProvider.credential(
                                    email: currentUser!.email!,
                                    password: passwordCtrl.text);
                            await currentUser!
                                .reauthenticateWithCredential(credential);

                            await currentUser!.verifyBeforeUpdateEmail(
                                newEmailCtrl.text.trim());

                            if (context.mounted) {
                              Navigator.pop(context);
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text("Đã gửi xác thực"),
                                  content: Text(
                                      "Vui lòng kiểm tra hòm thư ${newEmailCtrl.text.trim()} và bấm vào link xác nhận."),
                                  actions: [
                                    TextButton(
                                        onPressed: () => Navigator.pop(ctx),
                                        child: const Text("Đã hiểu"))
                                  ],
                                ),
                              );
                            }
                          } on FirebaseAuthException catch (e) {
                            String msg = "Lỗi đổi email";
                            if (e.code == 'wrong-password') {
                              msg = "Mật khẩu không đúng";
                            }
                            if (e.code == 'email-already-in-use') {
                              msg = "Email này đã được sử dụng";
                            }
                            _showSnackBar(msg, isError: true);
                          } catch (e) {
                            _showSnackBar("Lỗi: $e", isError: true);
                          } finally {
                            if (context.mounted) {
                              setState(() => isDialogLoading = false);
                            }
                          }
                        }
                      },
                child: const Text("Gửi xác thực"),
              ),
            ],
          );
        });
      },
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating, // Thông báo nổi đẹp hơn
        backgroundColor: isError ? Colors.red : _accentColor));
  }

  // --- UI BUILD CHÍNH ---
  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Center(child: Text("Chưa đăng nhập"));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5), // Nền xám rất nhạt cho nội dung
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Lỗi tải dữ liệu"));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>?;
          if (data == null) {
            return const Center(child: Text("Không tìm thấy user"));
          }

          if (!_isInitialized) {
            _nameCtrl.text = data['fullName'] ?? '';
            _phoneCtrl.text = data['phone'] ?? '';
            _isInitialized = true;
          }

          String currentAddress = data['address'] ?? "Chưa cập nhật địa chỉ";

          return CustomScrollView(
            slivers: [
              // --- 1. HEADER HIỆN ĐẠI MÀU TỐI ---
              SliverAppBar(
                expandedHeight: 220.0,
                pinned: true,
                backgroundColor: _darkHeaderColor, // Đen khói
                elevation: 0,
                // Bo tròn góc dưới của Appbar
                shape: const RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(30)),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Nền trang trí nhẹ
                      Container(
                        decoration: BoxDecoration(
                          color: _darkHeaderColor,
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(30)),
                        ),
                      ),
                      // Nội dung Header
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 20),
                          // Avatar có viền
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 10)
                                ]),
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: Colors.grey[200],
                              child: Icon(Icons.person,
                                  size: 55, color: Colors.grey[400]),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            data['email'] ?? currentUser?.email ?? '',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                                color: _accentColor.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color:
                                        _accentColor.withValues(alpha: 0.5))),
                            child: Text(
                              "Thành viên",
                              style: TextStyle(
                                  color: _accentColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold),
                            ),
                          )
                        ],
                      ),
                    ],
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.logout_rounded,
                        color: Colors.redAccent),
                    onPressed: () => _showLogoutDialog(context),
                  )
                ],
              ),

              // --- 2. BODY VỚI CÁC THẺ CARD ---
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 25, 20,
                      100), // Padding bottom lớn để tránh bị Nav che
                  child: Column(
                    children: [
                      // Section 1: Thông tin
                      _buildSectionHeader("Thông tin cá nhân"),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: _boxDecoration(),
                        child: Column(
                          children: [
                            _buildTextField(_nameCtrl, "Họ và tên",
                                Icons.person_outline_rounded),
                            const SizedBox(height: 15),
                            _buildTextField(_phoneCtrl, "Số điện thoại",
                                Icons.phone_android_rounded),
                          ],
                        ),
                      ),
                      const SizedBox(height: 25),

                      // Section 2: Địa chỉ
                      _buildSectionHeader("Địa chỉ nhận hàng"),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: _boxDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.location_on,
                                    color: _accentColor, size: 28),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text("Địa chỉ hiện tại:",
                                          style: TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12)),
                                      const SizedBox(height: 4),
                                      Text(
                                        currentAddress,
                                        style: const TextStyle(
                                            fontSize: 15,
                                            height: 1.3,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87),
                                      ),
                                    ],
                                  ),
                                )
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 15),
                              child: Divider(height: 1),
                            ),

                            // Nút mở rộng/thu gọn
                            InkWell(
                              onTap: () {
                                setState(() {
                                  _isEditingAddress = !_isEditingAddress;
                                });
                              },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 12),
                                decoration: BoxDecoration(
                                    color: _isEditingAddress
                                        ? Colors.grey[100]
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: _isEditingAddress
                                            ? Colors.grey[300]!
                                            : Colors.transparent)),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _isEditingAddress
                                          ? Icons.keyboard_arrow_up
                                          : Icons.edit_location_alt_rounded,
                                      color: _accentColor,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _isEditingAddress
                                          ? "Hủy thay đổi"
                                          : "Thay đổi địa chỉ mới",
                                      style: TextStyle(
                                          color: _accentColor,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Form địa chỉ mở rộng
                            AnimatedCrossFade(
                              firstChild: Container(),
                              secondChild: Column(
                                children: [
                                  const SizedBox(height: 20),
                                  _buildAddressDropdowns(),
                                  const SizedBox(height: 12),
                                  _buildTextField(_streetCtrl,
                                      "Số nhà, tên đường", Icons.home_rounded),
                                ],
                              ),
                              crossFadeState: _isEditingAddress
                                  ? CrossFadeState.showSecond
                                  : CrossFadeState.showFirst,
                              duration: const Duration(milliseconds: 300),
                            )
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      // Section 3: Bảo mật
                      _buildSectionHeader("Bảo mật"),
                      Container(
                        decoration: _boxDecoration(),
                        child: Column(
                          children: [
                            _buildListTile(
                                icon: Icons.lock_outline_rounded,
                                title: "Đổi mật khẩu",
                                onTap: () =>
                                    _showChangePasswordDialog(context)),
                            const Divider(height: 1, indent: 60),
                            _buildListTile(
                                icon: Icons.email_outlined,
                                title: "Đổi Email đăng nhập",
                                onTap: () => _showChangeEmailDialog(context)),
                          ],
                        ),
                      ),

                      const SizedBox(height: 40),

                      // Button Lưu - STYLE MỚI
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                _accentColor, // Màu Hồng Tím Profile
                            shadowColor: _accentColor.withValues(alpha: 0.4),
                            elevation: 8,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: _isLoading ? null : _updateProfile,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : const Text("LƯU THÔNG TIN",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // --- WIDGET CON & HELPER (STYLE MỚI) ---

  Widget _buildListTile(
      {required IconData icon,
      required String title,
      required VoidCallback onTap}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.black87, size: 20),
      ),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded,
          size: 16, color: Colors.grey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      onTap: onTap,
    );
  }

  Widget _buildAddressDropdowns() {
    return Column(
      children: [
        _buildDropdown(
            hint: "Tỉnh / Thành phố",
            value: _selectedProvince,
            items: _provinces
                .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                .toList(),
            onChanged: (val) {
              setState(() {
                _selectedProvince = val;
                _districts = [];
                _wards = [];
                _selectedDistrict = null;
                _selectedWard = null;
              });
              if (val != null) {
                _fetchDistricts(val.code);
              }
            }),
        const SizedBox(height: 12),
        _buildDropdown(
            hint: "Quận / Huyện",
            value: _selectedDistrict,
            items: _districts
                .map((d) => DropdownMenuItem(value: d, child: Text(d.name)))
                .toList(),
            onChanged: (val) {
              setState(() {
                _selectedDistrict = val;
                _wards = [];
                _selectedWard = null;
              });
              if (val != null) {
                _fetchWards(val.code);
              }
            }),
        const SizedBox(height: 12),
        _buildDropdown(
          hint: "Phường / Xã",
          value: _selectedWard,
          items: _wards
              .map((w) => DropdownMenuItem(value: w, child: Text(w.name)))
              .toList(),
          onChanged: (val) => setState(() => _selectedWard = val),
        ),
      ],
    );
  }

  // Widget Dropdown chung
  Widget _buildDropdown<T>(
      {required String hint,
      required T? value,
      required List<DropdownMenuItem<T>> items,
      required Function(T?) onChanged}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          hint: Text(hint,
              style: TextStyle(color: Colors.grey[500], fontSize: 14)),
          value: value,
          isExpanded: true,
          items: items,
          onChanged: onChanged,
          icon:
              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 5),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(title.toUpperCase(),
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                fontSize: 13,
                letterSpacing: 1.2)),
      ),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 10)),
      ],
    );
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey[600]),
        prefixIcon: Icon(icon,
            color: _accentColor.withValues(alpha: 0.7)), // Icon màu hồng nhạt
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _accentColor, width: 2)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Icon(Icons.warning_amber_rounded, color: Colors.red),
          SizedBox(width: 10),
          Text("Đăng xuất")
        ]),
        content: const Text("Bạn có chắc chắn muốn thoát không?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Hủy", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) {
                return;
              }
              Navigator.of(context)
                  .pushNamedAndRemoveUntil('/', (route) => false);
            },
            child: const Text("Thoát", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
