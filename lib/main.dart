// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart'; // ✅ Tambah provider
import 'package:service/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_value/shared_value.dart';

import 'package:service/custom/scrolling.dart';
import 'package:service/helpers/shared_value_helper.dart';
import 'package:service/repositories/auth_repository.dart';
import 'package:service/screens/auth/login.dart';
import 'package:service/screens/view/home_page.dart';
import 'package:service/screens/view/splash_screen.dart';
import 'package:service/services/database_helper.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

// Import provider kamu
import 'package:service/providers/order_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: const Center(child: Text("Terjadi error")),
    );
  };

  final prefs = await SharedPreferences.getInstance();

  await prefs.clear();

  final isLoggedIn = prefs.getBool('is_logged_in') ?? false;
  final userName = prefs.getString('user_name') ?? "User";

  final dbHelper = DatabaseHelper();
  await dbHelper.database;

  runApp(
    SharedValue.wrapApp(
      // Bungkus dengan Provider supaya semua widget bisa akses OrderProvider
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => OrderProvider()),
        ],
        child: MyApp(
          loggedIn: isLoggedIn,
          userName: userName,
        ),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  final bool loggedIn;
  final String userName;

  const MyApp({
    super.key,
    required this.loggedIn,
    required this.userName,
  });

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Service',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
      ),
      themeMode: ThemeMode.light,
      scrollBehavior: MyCustomScrollerBehavior(),
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', 'US'),
        Locale('id', 'ID'),
      ],
      home: const SessionValidator(),
    );
  }
}

class SessionValidator extends StatefulWidget {
  const SessionValidator({super.key});

  @override
  State<SessionValidator> createState() => _SessionValidatorState();
}

class _SessionValidatorState extends State<SessionValidator> {
  late Future<bool> _sessionValidFuture;

  @override
  void initState() {
    super.initState();
    _sessionValidFuture = validateSession();
  }

  Future<bool> validateSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    final isLoggedIn = prefs.getBool('is_logged_in') ?? false;

    user_name.$ = prefs.getString('user_name') ?? "User";
    user_name.save();

    if (isLoggedIn && token != null) {
      final valid = await checkTokenValid(token);
      if (valid) {
        return true;
      } else {
        await performLogout();
        return false;
      }
    }

    return false;
  }

  Future<void> performLogout() async {
    final dbAuth = AuthRepository();
    await dbAuth.getLogoutResponse();

    final dbHelper = DatabaseHelper();
    await dbHelper.database;
    await dbHelper.clearStocksTable();

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  Future<bool> checkTokenValid(String token) async {
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.BASE_URL}/user'),
        headers: {
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) return true;
      if (response.statusCode == 401) return false;

      return true; // untuk error lain, anggap masih login
    } catch (e) {
      return true; // koneksi error → jangan logout
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _sessionValidFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        } else if (snapshot.hasData && snapshot.data == true) {
          return HomePage(name: user_name.$ ?? "User");
        } else {
          return Login();
        }
      },
    );
  }
}
