// To parse this JSON data, do
//
//     final loginResponse = loginResponseFromJson(jsonString);

import 'dart:convert';

LoginResponse loginResponseFromJson(String str) =>
    LoginResponse.fromJson(json.decode(str));

String loginResponseToJson(LoginResponse data) => json.encode(data.toJson());

class LoginResponse {
  LoginResponse({
    this.result,
    this.message,
    this.access_token,
    this.token_type,
    this.expires_at,
    this.user,
  });

  bool? result;
  var message;
  String? access_token;
  String? token_type;
  DateTime? expires_at;
  User? user;

  factory LoginResponse.fromJson(Map<String, dynamic> json) => LoginResponse(
        result: json["result"],
        message: json["message"],
        access_token:
            json["access_token"] == null ? null : json["access_token"],
        token_type: json["token_type"] == null ? null : json["token_type"],
        expires_at: json["expires_at"] == null
            ? null
            : DateTime.tryParse(json["expires_at"].toString()),
        user: json["data"] == null ? null : User.fromJson(json["data"]),
      );

  Map<String, dynamic> toJson() => {
        "result": result,
        "message": message,
        "access_token": access_token == null ? null : access_token,
        "token_type": token_type == null ? null : token_type,
        "expires_at": expires_at == null ? null : expires_at!.toIso8601String(),
        "user": user == null ? null : user!.toJson(),
      };
}

class User {
  User({
    this.id,
    this.type,
    this.name,
    this.email,
    this.avatar,
    this.avatar_original,
    this.phone,
    this.is_salesman,
    this.emailVerified,
    this.salescode,
  });

  String? id;
  String? type;
  String? name;
  String? email;
  String? avatar;
  String? avatar_original;
  String? phone;
  String? salescode;
  bool? is_salesman;
  bool? emailVerified;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json["id"],
        type: json["type"],
        name: json["name"],
        email: json["email"],
        avatar: json["avatar"],
        avatar_original: json["avatar_original"],
        phone: json["phone"],
        is_salesman: json["is_salesman"],
        emailVerified: json["email_verified"],
        salescode: json["salescode"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "type": type,
        "name": name,
        "email": email,
        "avatar": avatar,
        "avatar_original": avatar_original,
        "phone": phone,
        "is_salesman": is_salesman,
        "email_verified": emailVerified,
        "salescode": salescode
      };
}
