import 'dart:convert';

class City {
  String? code;
  String? name;

  /// Kode provinsi induk (dulu menyimpan nama provinsi, sekarang kode).
  String? province;
  String? modified;

  City({
    this.code,
    this.name,
    this.province,
    this.modified,
  });

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      code: (json['code'] ?? json['kode'])?.toString(),
      name: json['name'] ?? json['nama'],
      province: (json['province'] ??
              json['provinsi'] ??
              json['province_code'] ??
              json['kode_provinsi'])
          ?.toString(),
      modified: json['modified'] ?? json['updated_at'] ?? json['updatedAt'],
    );
  }

  factory City.fromMap(Map<String, dynamic> map) {
    return City(
      code: map['code']?.toString(),
      name: map['name'],
      province: map['province'],
      modified: map['modified'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      // kolom NOT NULL → jangan sampai null
      'province': province ?? '',
      'modified': modified ?? DateTime.now().toIso8601String(),
    };
  }

  String toJson() => jsonEncode(toMap());

  static City fromJsonString(String source) =>
      City.fromJson(jsonDecode(source));
}
