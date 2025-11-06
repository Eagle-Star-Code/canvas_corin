import 'dart:convert';

class Customer {
  final String kode;
  final String nama;
  final String telepon;
  final String kota;
  final String provinsi;
  final String kecamatan;
  final String alamat;
  final String alamatGudang;
  final String nik;
  final int number;

  Customer({
    required this.kode,
    required this.nama,
    required this.telepon,
    required this.kota,
    required this.provinsi,
    required this.kecamatan,
    required this.alamat,
    required this.alamatGudang,
    required this.nik,
    required this.number,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      kode: (json['kode'] ?? '').toString().trim(),
      nama: (json['nama'] ?? '').toString().trim(),
      telepon: (json['telepon'] ?? '').toString().trim(),
      kota: (json['kota'] ?? '').toString().trim(),
      provinsi: (json['provinsi'] ?? '').toString().trim(),
      kecamatan: (json['kecamatan'] ?? '').toString().trim(),
      alamat: (json['alamat'] ?? '').toString().trim(),
      alamatGudang: (json['alamatgudang'] ?? '').toString().trim(),
      nik: (json['nik'] ?? '').toString().trim(),
      number: int.tryParse(json['number']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'kode': kode,
      'nama': nama,
      'telepon': telepon,
      'kota': kota,
      'provinsi': provinsi,
      'kecamatan': kecamatan,
      'alamat': alamat,
      'alamatgudang': alamatGudang,
      'nik': nik,
      'number': number,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      kode: (map['kode'] ?? '').toString(),
      nama: (map['nama'] ?? '').toString(),
      telepon: (map['telepon'] ?? '').toString(),
      kota: (map['kota'] ?? '').toString(),
      provinsi: (map['provinsi'] ?? '').toString(),
      kecamatan: (map['kecamatan'] ?? '').toString(),
      alamat: (map['alamat'] ?? '').toString(),
      alamatGudang: (map['alamatgudang'] ?? '').toString(),
      nik: (map['nik'] ?? '').toString(),
      number: int.tryParse(map['number']?.toString() ?? '0') ?? 0,
    );
  }

  String toJson() => jsonEncode(toMap());
}
