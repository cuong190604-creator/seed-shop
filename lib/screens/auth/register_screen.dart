import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- MODELS ĐỊA CHỈ ---
class Province {
  final int code;
  final String name;
  Province({required this.code, required this.name});
  factory Province.fromJson(Map<String, dynamic> json) =>
      Province(code: json['code'], name: json['name']);

  // Cần override == và hashCode để Dropdown nhận diện object đúng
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
// ------------------------------

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Controller
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _streetController = TextEditingController();
  final _phoneController = TextEditingController();

  // Địa chỉ
  List<Province> _provinces = [];
  List<District> _districts = [];
  List<Ward> _wards = [];

  Province? _selectedProvince;
  District? _selectedDistrict;
  Ward? _selectedWard;

  bool _isLoading = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _fetchProvinces();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _streetController.dispose();
    _phoneController.dispose();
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
      debugPrint("Lỗi lấy tỉnh: $e");
    }
  }

  Future<void> _fetchDistricts(int provinceCode) async {
    try {
      final response = await http.get(Uri.parse(
          'https://provinces.open-api.vn/api/p/$provinceCode?depth=2'));
      if (response.statusCode == 200) {
        var data = json.decode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _districts = (data['districts'] as List)
                .map((json) => District.fromJson(json))
                .toList();
            _selectedDistrict = null; // Reset huyện
            _wards = []; // Xóa xã cũ
            _selectedWard = null; // Reset xã
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi lấy huyện: $e");
    }
  }

  Future<void> _fetchWards(int districtCode) async {
    try {
      final response = await http.get(Uri.parse(
          'https://provinces.open-api.vn/api/d/$districtCode?depth=2'));
      if (response.statusCode == 200) {
        var data = json.decode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _wards = (data['wards'] as List)
                .map((json) => Ward.fromJson(json))
                .toList();
            _selectedWard = null; // Reset xã
          });
        }
      }
    } catch (e) {
      debugPrint("Lỗi lấy xã: $e");
    }
  }

  // --- HÀM ĐĂNG KÝ ---
  Future<void> _register() async {
    if (_emailController.text.isEmpty ||
        _fullNameController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _streetController.text.isEmpty ||
        _selectedProvince == null ||
        _selectedDistrict == null ||
        _selectedWard == null) {
      _showMessage("Vui lòng điền đầy đủ thông tin và địa chỉ", isError: true);
      return;
    }

    if (_passwordController.text != _confirmController.text) {
      _showMessage("Mật khẩu xác nhận không khớp", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    String fullAddress =
        "${_streetController.text.trim()}, ${_selectedWard!.name}, ${_selectedDistrict!.name}, ${_selectedProvince!.name}";

    try {
      UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (userCredential.user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set({
          'uid': userCredential.user!.uid,
          'email': _emailController.text.trim(),
          'fullName': _fullNameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': fullAddress,
          'createdAt': FieldValue.serverTimestamp(),
          'role': 'user',
        });

        if (mounted) {
          _showMessage("Đăng ký thành công!", isError: false);
          Navigator.pop(context);
        }
      }
    } on FirebaseAuthException catch (e) {
      String message = "Lỗi đăng ký";
      if (e.code == 'weak-password') message = "Mật khẩu quá yếu";
      if (e.code == 'email-already-in-use') message = "Email đã được sử dụng";
      _showMessage(message, isError: true);
    } catch (e) {
      _showMessage("Lỗi: $e", isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red[700] : Colors.green[700],
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // --- GIAO DIỆN ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1B5E20)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE8F5E9),
              Color(0xFFC8E6C9),
              Color(0xFF43A047),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10),
            child: Column(
              children: [
                const Icon(Icons.app_registration,
                    size: 50, color: Color(0xFF2E7D32)),
                const SizedBox(height: 10),
                const Text(
                  "Tạo Tài Khoản",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                    fontFamily: 'Serif',
                  ),
                ),
                const Text(
                  "Gia nhập cộng đồng Green Seeds",
                  style: TextStyle(color: Color(0xFF388E3C)),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "Thông tin cá nhân",
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32)),
                      ),
                      const SizedBox(height: 15),
                      _buildInput(_fullNameController, "Họ và tên",
                          Icons.person_outline),
                      const SizedBox(height: 15),
                      _buildInput(
                          _phoneController, "Số điện thoại", Icons.phone),
                      const SizedBox(height: 15),
                      _buildInput(
                          _emailController, "Email", Icons.email_outlined),
                      const SizedBox(height: 15),

                      _buildPasswordInput(
                          _passwordController, "Mật khẩu", _obscurePass, () {
                        setState(() => _obscurePass = !_obscurePass);
                      }),
                      const SizedBox(height: 15),

                      _buildPasswordInput(_confirmController,
                          "Nhập lại mật khẩu", _obscureConfirm, () {
                        setState(() => _obscureConfirm = !_obscureConfirm);
                      }),
                      const SizedBox(height: 25),
                      const Divider(),
                      const SizedBox(height: 10),

                      const Text(
                        "Địa chỉ nhận hàng",
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E7D32)),
                      ),
                      const SizedBox(height: 15),

                      // DROPDOWNS (Đã sửa lỗi)
                      _buildDropdown<Province>(
                        "Tỉnh / Thành phố",
                        _selectedProvince,
                        _provinces,
                        (Province p) => p.name,
                        (val) {
                          setState(() {
                            _selectedProvince = val;
                            _districts = [];
                            _wards = [];
                            _selectedDistrict = null;
                            _selectedWard = null;
                          });
                          if (val != null) _fetchDistricts(val.code);
                        },
                      ),
                      const SizedBox(height: 15),

                      _buildDropdown<District>(
                        "Quận / Huyện",
                        _selectedDistrict,
                        _districts,
                        (District d) => d.name,
                        (val) {
                          setState(() {
                            _selectedDistrict = val;
                            _wards = [];
                            _selectedWard = null;
                          });
                          if (val != null) _fetchWards(val.code);
                        },
                      ),
                      const SizedBox(height: 15),

                      _buildDropdown<Ward>(
                        "Phường / Xã",
                        _selectedWard,
                        _wards,
                        (Ward w) => w.name,
                        (val) => setState(() => _selectedWard = val),
                      ),
                      const SizedBox(height: 15),

                      _buildInput(_streetController, "Số nhà, tên đường",
                          Icons.home_outlined),
                      const SizedBox(height: 30),

                      SizedBox(
                        height: 55,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2E7D32),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 5,
                          ),
                          onPressed: _isLoading ? null : _register,
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white)
                              : const Text(
                                  "ĐĂNG KÝ NGAY",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- WIDGETS DÙNG CHUNG ---

  InputDecoration _commonInputDeco(String label, IconData? icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.green[800]),
      prefixIcon: icon != null ? Icon(icon, color: Colors.green[600]) : null,
      filled: true,
      fillColor: Colors.green[50],
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.green.withValues(alpha: 0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
    );
  }

  Widget _buildInput(
      TextEditingController controller, String label, IconData icon) {
    return TextField(
      controller: controller,
      decoration: _commonInputDeco(label, icon),
    );
  }

  Widget _buildPasswordInput(TextEditingController controller, String label,
      bool obscure, VoidCallback onToggle) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: _commonInputDeco(label, Icons.lock_outline).copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off : Icons.visibility,
            color: Colors.green[700],
          ),
          onPressed: onToggle,
        ),
      ),
    );
  }

  // Widget Dropdown đã sửa lỗi Deprecated và Logic UI
  Widget _buildDropdown<T>(
    String label,
    T? value,
    List<T> items,
    String Function(T) getName,
    void Function(T?) onChanged,
  ) {
    return DropdownButtonFormField<T>(
      // Key giúp Flutter nhận biết widget cần vẽ lại khi value thay đổi (ví dụ reset về null)
      key: ValueKey(value),
      decoration: _commonInputDeco(label, Icons.location_on_outlined),
      // Thay value = initialValue theo chuẩn mới
      initialValue: value,
      isExpanded: true,
      items: items.map((T item) {
        return DropdownMenuItem(
          value: item,
          child: Text(
            getName(item),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: onChanged,
      icon: const Icon(Icons.arrow_drop_down, color: Colors.green),
    );
  }
}
