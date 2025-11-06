// Stock Model
class Stock {
  final String kode;
  final String nama;
  final String unitjual;
  final String unit1;
  final int unit1angka;
  final String unit2;
  final int unit2angka;
  final String unit3;
  final int unit3angka;
  final String unit4;
  final int unit4angka;
  final String unit5;
  final int unit5angka;
  final int qty;
  final double harga;
  final String? alias;
  final double hargaMin;
  final String noCanvaser;
  final int nourutCanvaser;
  final String? noSo;
  final int? nourutSo;
  final bool service;
  final String custcode;
  final bool bonus;
  final String salesman;
  final int seqtime;

  Stock({
    required this.kode,
    required this.nama,
    required this.unitjual,
    required this.unit1,
    required this.unit1angka,
    required this.unit2,
    required this.unit2angka,
    required this.unit3,
    required this.unit3angka,
    required this.unit4,
    required this.unit4angka,
    required this.unit5,
    required this.unit5angka,
    required this.qty,
    required this.harga,
    this.alias,
    required this.hargaMin,
    required this.noCanvaser,
    required this.nourutCanvaser,
    required this.noSo,
    required this.nourutSo,
    required this.service,
    required this.custcode,
    required this.bonus,
    required this.salesman,
    required this.seqtime,
  });

  factory Stock.fromJson(Map<String, dynamic> json) => Stock(
        kode: json['kode'] ?? '',
        nama: json['nama'] ?? '',
        unitjual: json['unitjual'] ?? '',
        unit1: json['unit1'] ?? '',
        unit1angka: json['unit1angka'] ?? 0,
        unit2: json['unit2'] ?? '',
        unit2angka: json['unit2angka'] ?? 0,
        unit3: json['unit3'] ?? '',
        unit3angka: json['unit3angka'] ?? 0,
        unit4: json['unit4'] ?? '',
        unit4angka: json['unit4angka'] ?? 0,
        unit5: json['unit5'] ?? '',
        unit5angka: json['unit5angka'] ?? 0,
        qty: json['qty'] ?? 0,
        harga: json['harga'] ?? 0,
        alias: json['alias'],
        hargaMin: json['harga_min'] ?? 0,
        noCanvaser: json['no_canvaser'] ?? '',
        nourutCanvaser: json['nourut_canvaser'] ?? 0,
        noSo: json['no_so'] ?? '',
        nourutSo: json['nourut_so'] ?? 0,
        service: json['service'] ?? false,
        custcode: json['custcode'] ?? '',
        bonus: json['bonus'] ?? false,
        salesman: json['salesman'] ?? '',
        seqtime: json['seqtime'] ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'kode': kode,
        'nama': nama,
        'unitjual': unitjual,
        'unit1': unit1,
        'unit1angka': unit1angka,
        'unit2': unit2,
        'unit2angka': unit2angka,
        'unit3': unit3,
        'unit3angka': unit3angka,
        'unit4': unit4,
        'unit4angka': unit4angka,
        'unit5': unit5,
        'unit5angka': unit5angka,
        'qty': qty,
        'harga': harga,
        'alias': alias,
        'harga_min': hargaMin,
        'no_canvaser': noCanvaser,
        'nourut_canvaser': nourutCanvaser,
        'no_so': noSo,
        'nourut_so': nourutSo,
        'service': service ? 1 : 0,
        'custcode': custcode,
        'bonus': bonus ? 1 : 0,
        'salesman': salesman,
        'seqtime': seqtime,
      };

  factory Stock.fromMap(Map<String, dynamic> map) => Stock(
        kode: map['kode'],
        nama: map['nama'],
        unitjual: map['unitjual'],
        unit1: map['unit1'],
        unit1angka: map['unit1angka'],
        unit2: map['unit2'],
        unit2angka: map['unit2angka'],
        unit3: map['unit3'],
        unit3angka: map['unit3angka'],
        unit4: map['unit4'],
        unit4angka: map['unit4angka'],
        unit5: map['unit5'],
        unit5angka: map['unit5angka'],
        qty: map['qty'],
        harga: map['harga'],
        alias: map['alias'],
        hargaMin: map['harga_min'],
        noCanvaser: map['no_canvaser'],
        nourutCanvaser: map['nourut_canvaser'],
        noSo: map['no_so'],
        nourutSo: map['nourut_so'],
        service: map['service'] == 1,
        custcode: map['custcode'],
        bonus: map['bonus'] == 1,
        salesman: map['salesman'],
        seqtime: map['seqtime'],
      );
}
