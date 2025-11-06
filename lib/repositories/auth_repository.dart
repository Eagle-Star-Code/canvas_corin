import 'dart:convert';

import 'package:service/app_config.dart';
import 'package:service/data_model/login_response.dart';
import 'package:service/data_model/logout_response.dart';
import 'package:service/helpers/shared_value_helper.dart';
import 'package:service/repositories/api-request.dart';

class AuthRepository {
  Future<LoginResponse> getLoginResponse(
      String? email, String password, String loginBy, String deviceName) async {
    var post_body = jsonEncode({
      "email": "$email",
      "password": "$password",
      "device_name": deviceName
    });

    print("coba" + post_body);

    String url = ("${AppConfig.BASE_URL}");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Accept": "*/*",
          "Content-Type": "application/json",
          "App-Language": app_language.$!,
        },
        body: post_body);
    print("body" + response.body);
    print("Email: $email, Password: $password, LoginBy: $loginBy");
    print("Request URL: $url");
    print("Request Body: $post_body");
    return loginResponseFromJson(response.body);
  }

  Future<LogoutResponse> getLogoutResponse() async {
    String url = ("${AppConfig.BASE_URL}/logout");
    final response = await ApiRequest.get(
      url: url,
      headers: {
        "Authorization": "Bearer ${access_token.$}",
        "App-Language": app_language.$!,
      },
    );

    return logoutResponseFromJson(response.body);
  }

  Future<LoginResponse> getUserByTokenResponse() async {
    var post_body = jsonEncode({"access_token": "${access_token.$}"});

    String url = ("${AppConfig.BASE_URL}/auth/info");
    if (access_token.$!.isNotEmpty) {
      final response = await ApiRequest.post(
          url: url,
          headers: {
            "Content-Type": "application/json",
            "App-Language": app_language.$!,
          },
          body: post_body);

      return loginResponseFromJson(response.body);
    }
    return LoginResponse();
  }
}
