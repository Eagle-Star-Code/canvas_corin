import 'dart:convert';

class City {
  String? name;
  String? province;

  City({
    this.name,
    this.province,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      name: json['name'],
      province: json['province'],
    );
  }

  factory City.fromMap(Map<String, dynamic> map) {
    return City(
      name: map['name'],
      province: map['province'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'province': province,
    };
  }

  String toJson() => jsonEncode(toMap());

  static City fromJsonString(String source) =>
      City.fromJson(jsonDecode(source));
}
