import 'package:shared_preferences/shared_preferences.dart';

var this_year = DateTime.now().year.toString();

class AppConfig {
  static String copyright_text =
      "@ Canvas" + this_year; 
  static String app_name = "CANVAS"; 
  static String system_key = "4693ab8d-aa42-493a-954d-8945583307be";
  static String purchase_code = "4693ab8d-aa42-493a-954d-8945583307be";
  static const bool USE_PUSH_NOTIFICATION = false;
  static const bool USE_GOOGLE_MAP = true;
  static const String GOOGLE_MAP_API_KEY = "";

  static Future<Map<String, String>> getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('user_token') ?? '';

    return {
      "Content-Type": "application/json",
      "Accept": "application/json",
      "System-Key": system_key,
      "Authorization": "Bearer $token"
    };
  }

  static String default_language = "en";
  static String mobile_app_code = "en";
  static bool app_language_rtl = false;

  static const bool HTTPS = false;
  static const DOMAIN_PATH = "139.255.49.141:701"; 

  static const String API_ENDPATH = "maxxi/kanvas";
  static const String PROTOCOL = HTTPS ? "https://" : "http://";
  static const String RAW_BASE_URL = "${PROTOCOL}${DOMAIN_PATH}";
  static const String BASE_URL = "${RAW_BASE_URL}/${API_ENDPATH}";

  @override
  String toString() {
    return super.toString();
  }
}
