import 'dart:convert';

class Province {
  String? name;

  Province({
    this.name,
  });

  factory Province.fromJson(Map<String, dynamic> json) {
    return Province(
      name: json['name'],
    );
  }

  factory Province.fromMap(Map<String, dynamic> map) {
    return Province(
      name: map['name'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
    };
  }

  String toJson() => jsonEncode(toMap());

  static Province fromJsonString(String source) =>
      Province.fromJson(jsonDecode(source));
}
