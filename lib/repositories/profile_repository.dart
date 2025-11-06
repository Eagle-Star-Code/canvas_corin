import 'package:service/app_config.dart';
import 'package:service/data_model/user_info_response.dart';
import 'dart:convert';
import 'package:service/data_model/device_token_update_response.dart';
import 'package:service/helpers/shared_value_helper.dart';
import 'package:service/repositories/api-request.dart';

class ProfileRepository {
  Future<dynamic> getDeviceTokenUpdateResponse(String device_token) async {
    var post_body = jsonEncode({"device_token": "${device_token}"});

    String url = ("${AppConfig.BASE_URL}/profile/update-device-token");
    final response = await ApiRequest.post(
        url: url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${access_token.$}",
          "App-Language": app_language.$!,
        },
        body: post_body);

    return deviceTokenUpdateResponseFromJson(response.body);
  }

  Future<dynamic> getUserInfoResponse() async {
    String url = ("${AppConfig.BASE_URL}/customer/info");

    final response = await ApiRequest.get(url: url, headers: {
      "Authorization": "Bearer ${access_token.$}",
      "App-Language": app_language.$!,
    });

    return userInfoResponseFromJson(response.body);
  }
}
