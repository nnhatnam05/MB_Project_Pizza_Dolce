import 'package:flutter/material.dart';
import 'auth/login_page.dart';
import 'auth/home_page.dart';
import 'auth/signup_page.dart';
import 'auth/verify_code_page.dart';
import 'auth/forgot_page.dart';
import 'auth/reset_password_page.dart';
import 'core/token_storage.dart';
import 'foods/food_list_page.dart';
import 'foods/food_detail_page.dart';
import 'cart/cart_page.dart';
import 'profile/profile_page.dart';
import 'profile/addresses_page.dart';
import 'profile/add_address_page.dart';
import 'profile/edit_address_page.dart';
import 'auth/models.dart';
import 'orders/order_history_page.dart';

import 'vouchers/vouchers_page.dart';
import 'orders/payment_page.dart';
import 'orders/edit_order_page.dart';
import 'orders/detail_delivery_page.dart';
import 'chat/chat_page.dart';
import 'utils/global_context.dart';
import 'notifications/notifications_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const Color brand = Color(0xFF232F54);

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: brand, 
        brightness: Brightness.light,
        primary: brand,
        secondary: Colors.orange,
      ),
      useMaterial3: true,
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'Dolce Customer',
      navigatorKey: GlobalContext.navigatorKey,
      theme: base.copyWith(
        appBarTheme: const AppBarTheme(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(backgroundColor: brand, foregroundColor: Colors.white),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(foregroundColor: brand, side: const BorderSide(color: brand)),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF232F54),
          selectedItemColor: Colors.orange,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
        ),
      ),
      routes: {
        '/login': (_) => const LoginPage(),
        '/home': (_) => const HomePage(),
        '/signup': (_) => const SignupPage(),
        '/verify': (_) => const VerifyCodePage(),
        '/forgot': (_) => const ForgotPasswordPage(),
        '/reset': (_) => const ResetPasswordPage(),
        '/foods': (_) => const FoodListPage(),
        '/food': (_) => const FoodDetailPage(),
        '/cart': (_) => const CartPage(),
        '/profile': (_) => const ProfilePage(),
        '/addresses': (_) => const AddressesPage(),
        '/add-address': (_) => const AddAddressPage(),
        '/edit-address': (context) => EditAddressPage(address: ModalRoute.of(context)!.settings.arguments as CustomerAddressDTO),
        '/orders': (_) => const OrderHistoryPage(),
        '/vouchers': (_) => const VouchersPage(),
        '/payment': (context) => const PaymentPage(orderId: 0, orderNumber: '', amount: 0), // Placeholder route
        '/edit-order': (context) => const EditOrderPage(orderId: 0), // Placeholder route
        '/order-delivery': (context) => const DetailDeliveryPage(orderId: 0), // Placeholder, pass real id via MaterialPageRoute
        '/chat': (_) => const ChatPage(),
        '/notifications': (_) => const NotificationsPage(),
      },
      home: const _Splash(),
    );
  }
}

class _Splash extends StatefulWidget {
  const _Splash({super.key});

  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Initialize global context for DioClient
    GlobalContext.initDioContext();
    
    final token = await TokenStorage.readToken();
    if (!mounted) return;
    if (token != null && token.isNotEmpty) {
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
