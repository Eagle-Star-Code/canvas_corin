import 'dart:convert';
import 'dart:math';

import 'package:canvas/app_config.dart';
import 'package:canvas/custom/toast_component.dart';
import 'package:canvas/services/database_helper.dart';
import 'package:canvas/helpers/auth_helper.dart';
import 'package:canvas/helpers/shared_value_helper.dart';
import 'package:canvas/repositories/auth_repository.dart';
import 'package:canvas/repositories/profile_repository.dart';
import 'package:canvas/screens/auth/auth_ui.dart';
import 'package:crypto/crypto.dart';
import 'package:canvas/screens/view/home_page.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../custom/loading.dart';

class Login extends StatefulWidget {
  @override
  _LoginState createState() => _LoginState();
}

class _LoginState extends State<Login> {
  String _login_by = "email"; //phone or email
  String initialCountry = 'US';

  // PhoneNumber phoneCode = PhoneNumber(isoCode: 'US', dialCode: "+1");
  var countries_code = <String?>[];

  TextEditingController _emailController = TextEditingController();
  TextEditingController _passwordController = TextEditingController();
  bool _isPasswordVisible = false;

  @override
  void initState() {
    //on Splash Screen hide statusbar
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: [SystemUiOverlay.bottom]);
    super.initState();
  }

  Future<void> showProgressDialog(
      BuildContext context, String message, int current, int total) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text("$message..."),
            const SizedBox(height: 8),
            Text("Progress: ${(current / total * 100).toStringAsFixed(0)}%"),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    //before going to other screen show statusbar
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom]);
    super.dispose();
  }

  Future<void> saveUserAvatar(String avatarUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('avatar_original', avatarUrl);
  }

  onPressedLogin(ctx) async {
    FocusScope.of(context).unfocus();
    Loading.show(context);

    var email = _emailController.text.trim();
    var password = _passwordController.text;

    // ...lanjutan proses login seperti sebelumnya

    if (_login_by == 'email' && email.isEmpty) {
      Loading.close();
      ToastComponent.showDialog(context, "Enter email");
      return;
    } else if (password.isEmpty) {
      Loading.close();
      ToastComponent.showDialog(context, "Enter password");
      return;
    }

    var loginResponse = await AuthRepository()
        .getLoginResponse(email, password, _login_by, "android");
    print(loginResponse.toJson());

    // empty temp user id after logged in
    temp_user_id.$ = "";
    temp_user_id.save();

    if (loginResponse.result == false) {
      Loading.close();
      if (loginResponse.message.runtimeType == List) {
        ToastComponent.showDialog(context, loginResponse.message!.join("\n"));
      } else {
        ToastComponent.showDialog(context, loginResponse.message!.toString());
      }
      return;
    }

    String userName = loginResponse.user?.name ?? "User";

    ToastComponent.showDialog(context, loginResponse.message!);

    AuthHelper().setUserData(loginResponse);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_token', loginResponse.access_token ?? "");
    String salesCode = loginResponse.user?.salescode ?? "";
    print("Salescode user saat login: $salesCode");
    await prefs.setString('salescode', salesCode);

// Cek apakah user tidak null sebelum akses properti
    if (loginResponse.user != null) {
      await prefs.setString('email', loginResponse.user!.email ?? "");
      await prefs.setString('user_name', userName);

      await prefs.setBool('is_logged_in', true);
    } else {
      await prefs.setString('email', ""); // fallback kosong
      print("Peringatan: User null pada response login.");
    }

    int step = 0;
    int totalSteps = 6;

    try {
        // Step 1: Kota — fetchAndStore sudah cek `modified`, hanya update kalau beda
        step++;
        await showProgressDialog(
          context, "Mengambil data kota", step, totalSteps + 1);
        await DatabaseHelper.instance.fetchAndStoreCities();
        Navigator.pop(context);

        // Step 2: Provinsi — hanya di-download ulang kalau `modified` berubah
        step++;
        await showProgressDialog(
          context, "Mengambil data provinsi", step, totalSteps + 1);
        await DatabaseHelper.instance.fetchAndStoreProvinces();
        Navigator.pop(context);

        // Step 3: Kecamatan
        step++;
        await showProgressDialog(
          context, "Mengambil data kecamatan", step, totalSteps + 1);
        await DatabaseHelper.instance.fetchAndStoreDistricts();
        Navigator.pop(context);

        // Step 4: Kelurahan
        step++;
        await showProgressDialog(
          context, "Mengambil data kelurahan", step, totalSteps + 1);
        await DatabaseHelper.instance.fetchAndStoreVillages();
        Navigator.pop(context);

        // Step 5: Stok
        step++;
        await showProgressDialog(
          context, "Mengambil data stok", step, totalSteps + 1);
        await DatabaseHelper.instance.fetchAndStoreStocks();
        await DatabaseHelper.instance.checkSavedStocks();
        Navigator.pop(context);

        // Step 6: Customer
        step++;
        await showProgressDialog(
          context, "Mengambil data customer", step, totalSteps + 1);
        await DatabaseHelper.instance.fetchAndStoreCustomers();
        await DatabaseHelper.instance.checkSavedCustomers();
        Navigator.pop(context);

      // Step 5: Finalisasi → 100%
      await showProgressDialog(
          context, "Finalisasi data...", totalSteps + 1, totalSteps + 1);
      await Future.delayed(
          const Duration(milliseconds: 500)); // dummy finalisasi
      Navigator.pop(context);

      print("Semua data berhasil diambil dan disimpan.");
    } catch (e) {
      Navigator.pop(context); // Tutup dialog jika error
      Loading.close();
      ToastComponent.showDialog(context, "Gagal mengambil data: $e");
      return;
    }

    // push notification starts
    if (AppConfig.USE_PUSH_NOTIFICATION) {
      final FirebaseMessaging _fcm = FirebaseMessaging.instance;

      await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      String? fcmToken;
      try {
        fcmToken = await _fcm.getToken();
      } catch (e) {
        print('Caught exception: $e');
      }

      print("--fcm token--");
      if (fcmToken != null && is_logged_in.$) {
        await ProfileRepository().getDeviceTokenUpdateResponse(fcmToken);
      }
    }

    Loading.close();

    Navigator.push(context, MaterialPageRoute(builder: (context) {
      return HomePage(name: userName);
    }));
  }

  void showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text("Please wait, loading data..."),
            ],
          ),
        );
      },
    );
  }

  void closeLoadingDialog(BuildContext context) {
    Navigator.pop(context); // Nutup dialog
  }

  String generateNonce([int length = 32]) {
    final charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)])
        .join();
  }

  /// Returns the sha256 hash of [input] in hex notation.
  String sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  @override
  Widget build(BuildContext context) {
    final _screen_height = MediaQuery.of(context).size.height;
    final _screen_width = MediaQuery.of(context).size.width;
    return AuthScreen.buildScreen(buildBody(context, _screen_width));
  }

  Widget buildBody(BuildContext context, double screenWidth) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      child: Center(
        child: Container(
          width: screenWidth * 0.85,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  "LOGIN",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 30,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              Text(
                _login_by == "email" ? "Username" : "Phone",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              if (_login_by == "email")
                TextField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    hintText: "username",
                    prefixIcon: Icon(
                      Icons.email,
                      color: Colors.grey,
                    ),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          BorderSide(color: Color(0xffFB0202), width: 2),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                "Password",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _passwordController,
                obscureText: !_isPasswordVisible,
                decoration: InputDecoration(
                  hintText: "••••••••",
                  prefixIcon: Icon(
                    Icons.lock,
                    color: Colors.grey,
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible = !_isPasswordVisible;
                      });
                    },
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Color(0xffFB0202), width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xffFB0202),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    await onPressedLogin(context);
                  },
                  child: const Text(
                    "Log in",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              if (otp_addon_installed.$)
                Center(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _login_by = _login_by == "email" ? "phone" : "email";
                      });
                    },
                    child: Text(
                      _login_by == "email"
                          ? "or, Login with a phone number"
                          : "or, Login with an email",
                      style: TextStyle(
                        color: Color(0xffFB0202),
                        fontStyle: FontStyle.italic,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () {},
                      child: Text(
                        "Maxxi Canvas Ver S.6.0.8-P",
                        style: TextStyle(
                          color: Color(0xffAE0001),
                          fontSize: 14,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// Ver S.6.0.8-P perbaikan printer lagi
//perbaikan add customer
