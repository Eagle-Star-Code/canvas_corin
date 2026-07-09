import 'dart:convert';

class CustomerModel {
  final String kode;
  final String nama;
  final String telepon;
  final String telepon2;
  final String nohp;
  final String kota;
  final String provinsi;
  final String kecamatan;
  final String kelurahan;
  final String alamat;
  final String? alamat2;
  final String alamatGudang;
  final String noSo;
  final String asal;
  final String tujuan;
  final double ongkos;
  final String nik;
  final String? typeUnit;
  final String? rangka;
  final String? mesin;
  final int status;
  final int number;

  CustomerModel({
    required this.kode,
    required this.nama,
    required this.telepon,
    required this.telepon2,
    required this.nohp,
    required this.kota,
    required this.provinsi,
    required this.kecamatan,
    required this.kelurahan,
    required this.alamat,
    this.alamat2,
    required this.alamatGudang,
    required this.noSo,
    required this.asal,
    required this.tujuan,
    required this.ongkos,
    required this.nik,
    this.typeUnit,
    this.rangka,
    this.mesin,
    required this.status,
    required this.number,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      kode: (json['kode'] ?? '').toString().trim(),
      nama: (json['nama'] ?? '').toString().trim(),
      telepon: (json['telepon'] ?? '').toString().trim(),
      telepon2: (json['telepon2'] ?? '').toString().trim(),
      nohp: (json['nohp'] ?? '').toString().trim(),
      kota: (json['kota'] ?? '').toString().trim(),
      provinsi: (json['provinsi'] ?? '').toString().trim(),
      kecamatan: (json['kecamatan'] ?? '').toString().trim(),
      kelurahan: (json['kelurahan'] ?? '').toString().trim(),
      alamat: (json['alamat'] ?? '').toString().trim(),
      alamat2: json['alamat2']?.toString().trim(),
      alamatGudang: (json['alamatgudang'] ?? '').toString().trim(),
      noSo: (json['no_so'] ?? '').toString().trim(),
      asal: (json['asal'] ?? '').toString().trim(),
      tujuan: (json['tujuan'] ?? '').toString().trim(),
      ongkos: double.tryParse(json['ongkos']?.toString() ?? '0') ?? 0,
      nik: (json['nik'] ?? '').toString().trim(),
      typeUnit: json['type_unit']?.toString().trim(),
      rangka: json['rangka']?.toString().trim(),
      mesin: json['mesin']?.toString().trim(),
      status: int.tryParse(json['status']?.toString() ?? '0') ?? 0,
      number: int.tryParse(json['number']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'kode': kode,
      'nama': nama,
      'telepon': telepon,
      'telepon2': telepon2,
      'nohp': nohp,
      'kota': kota,
      'provinsi': provinsi,
      'kecamatan': kecamatan,
      'kelurahan': kelurahan,
      'alamat': alamat,
      'alamat2': alamat2,
      'alamatgudang': alamatGudang,
      'no_so': noSo,
      'asal': asal,
      'tujuan': tujuan,
      'ongkos': ongkos,
      'nik': nik,
      'type_unit': typeUnit,
      'rangka': rangka,
      'mesin': mesin,
      'status': status,
      'number': number,
    };
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      kode: (map['kode'] ?? '').toString(),
      nama: (map['nama'] ?? '').toString(),
      telepon: (map['telepon'] ?? '').toString(),
      telepon2: (map['telepon2'] ?? '').toString(),
      nohp: (map['nohp'] ?? '').toString(),
      kota: (map['kota'] ?? '').toString(),
      provinsi: (map['provinsi'] ?? '').toString(),
      kecamatan: (map['kecamatan'] ?? '').toString(),
      kelurahan: (map['kelurahan'] ?? '').toString(),
      alamat: (map['alamat'] ?? '').toString(),
      alamat2: map['alamat2']?.toString(),
      alamatGudang: (map['alamatgudang'] ?? '').toString(),
      noSo: (map['no_so'] ?? '').toString(),
      asal: (map['asal'] ?? '').toString(),
      tujuan: (map['tujuan'] ?? '').toString(),
      ongkos: double.tryParse(map['ongkos']?.toString() ?? '0') ?? 0,
      nik: (map['nik'] ?? '').toString(),
      typeUnit: map['type_unit']?.toString(),
      rangka: map['rangka']?.toString(),
      mesin: map['mesin']?.toString(),
      status: int.tryParse(map['status']?.toString() ?? '0') ?? 0,
      number: int.tryParse(map['number']?.toString() ?? '0') ?? 0,
    );
  }

  CustomerModel copyWith({
    String? kode,
    String? nama,
    String? telepon,
    String? telepon2,
    String? nohp,
    String? kota,
    String? provinsi,
    String? kecamatan,
    String? kelurahan,
    String? alamat,
    String? alamat2,
    String? alamatGudang,
    String? noSo,
    String? asal,
    String? tujuan,
    double? ongkos,
    String? nik,
    String? typeUnit,
    String? rangka,
    String? mesin,
    int? status,
    int? number,
  }) {
    return CustomerModel(
      kode: kode ?? this.kode,
      nama: nama ?? this.nama,
      telepon: telepon ?? this.telepon,
      telepon2: telepon2 ?? this.telepon2,
      nohp: nohp ?? this.nohp,
      kota: kota ?? this.kota,
      provinsi: provinsi ?? this.provinsi,
      kecamatan: kecamatan ?? this.kecamatan,
      kelurahan: kelurahan ?? this.kelurahan,
      alamat: alamat ?? this.alamat,
      alamat2: alamat2 ?? this.alamat2,
      alamatGudang: alamatGudang ?? this.alamatGudang,
      noSo: noSo ?? this.noSo,
      asal: asal ?? this.asal,
      tujuan: tujuan ?? this.tujuan,
      ongkos: ongkos ?? this.ongkos,
      nik: nik ?? this.nik,
      typeUnit: typeUnit ?? this.typeUnit,
      rangka: rangka ?? this.rangka,
      mesin: mesin ?? this.mesin,
      status: status ?? this.status,
      number: number ?? this.number,
    );
  }

  String toJson() => jsonEncode(toMap());
}
       