import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

// --- IMPORT PROVIDERS ---
import 'providers/cart_provider.dart';

// --- IMPORT SCREENS ---
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart'; // Import thêm màn hình đăng ký

// [QUAN TRỌNG]: Đảm bảo import đúng vị trí file MainHomeScreen
// Nếu file nằm ở lib/screens/home/main_home_screen.dart thì dùng dòng dưới:
import 'screens/home/main_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Seed Shop',
      theme: ThemeData(
        primarySwatch: Colors.green,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        fontFamily: 'Roboto',
      ),

      // --- CẤU HÌNH ĐIỀU HƯỚNG (NAVIGATION) ---

      // Màn hình đầu tiên khi mở app là Login
      initialRoute: '/',

      routes: {
        // Định nghĩa các đường dẫn
        '/': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const MainHomeScreen(),
      },
    );
  }
}
