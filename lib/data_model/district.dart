import 'dart:convert';

class District {
  String? code;
  String? name;

  /// Kode kota induk (dulu menyimpan nama kota, sekarang kode).
  String? kota;
  String? modified;

  District({
    this.code,
    this.name,
    this.kota,
    this.modified,
  });

  factory District.fromJson(Map<String, dynamic> json) {
    return District(
      code: (json['code'] ?? json['kode'])?.toString(),
      name: json['name'] ?? json['kecamatan'] ?? json['district'] ?? json['nama'],
      kota: (json['kota'] ?? json['city'] ?? json['kota_code'] ?? json['kode_kota'])
          ?.toString(),
      modified: json['modified'] ?? json['updated_at'] ?? json['updatedAt'],
    );
  }

  factory District.fromMap(Map<String, dynamic> map) {
    return District(
      code: map['code']?.toString(),
      name: map['name'],
      kota: map['kota'],
      modified: map['modified'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'kota': kota,
      'modified': modified ?? DateTime.now().toIso8601String(),
    };
  }

  String toJson() => jsonEncode(toMap());
}
