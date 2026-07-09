import 'dart:convert';

class Province {
  String? code;
  String? name;
  String? modified;

  Province({
    this.code,
    this.name,
    this.modified,
  });

  factory Province.fromJson(Map<String, dynamic> json) {
    return Province(
      code: (json['code'] ?? json['kode'])?.toString(),
      name: json['name'] ?? json['nama'] ?? json['provinsi'] ?? json['province'],
      modified: json['modified'] ?? json['updated_at'] ?? json['updatedAt'],
    );
  }

  factory Province.fromMap(Map<String, dynamic> map) {
    return Province(
      code: map['code']?.toString(),
      name: map['name'],
      modified: map['modified'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'modified': modified ?? DateTime.now().toIso8601String(),
    };
  }

  String toJson() => jsonEncode(toMap());

  static Province fromJsonString(String source) =>
      Province.fromJson(jsonDecode(source));
}
