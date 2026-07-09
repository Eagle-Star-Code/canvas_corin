import 'dart:convert';

class Village {
  String? code;
  String? name;

  /// Kode kecamatan induk (dulu menyimpan nama kecamatan, sekarang kode).
  String? district;
  String? modified;

  Village({
    this.code,
    this.name,
    this.district,
    this.modified,
  });

  factory Village.fromJson(Map<String, dynamic> json) {
    return Village(
      code: (json['code'] ?? json['kode'])?.toString(),
      name: json['name'] ?? json['kelurahan'] ?? json['village'] ?? json['nama'],
      district: (json['kecamatan'] ??
              json['district'] ??
              json['subdistrict'] ??
              json['kecamatan_code'])
          ?.toString(),
      modified: json['modified'] ?? json['updated_at'] ?? json['updatedAt'],
    );
  }

  factory Village.fromMap(Map<String, dynamic> map) {
    return Village(
      code: map['code']?.toString(),
      name: map['name'],
      district: map['district'],
      modified: map['modified'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'district': district,
      'modified': modified ?? DateTime.now().toIso8601String(),
    };
  }

  String toJson() => jsonEncode(toMap());
}
