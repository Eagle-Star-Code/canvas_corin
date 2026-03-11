import 'package:canvas/data_model/currency_response.dart';
import 'package:canvas/data_model/login_response.dart';
import 'package:flutter/material.dart';

class SystemConfig {
  static CurrencyInfo? defaultCurrency;
  static BuildContext? context;
  static CurrencyInfo? systemCurrency;
  static User? systemUser;
  static bool isShownSplashScreed = false;
}
