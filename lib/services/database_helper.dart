import 'dart:io';
import 'dart:typed_data';

import 'package:service/app_config.dart';
import 'package:service/data_model/OrderHistory.dart';
import 'package:service/data_model/customer.dart';
import 'package:service/data_model/city.dart';
import 'package:service/data_model/customer_model.dart';
import 'package:service/data_model/province.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:service/data_model/stock.dart';

class DatabaseHelper {
  var status;

  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();
  static DatabaseHelper get instance => _instance;
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'service.db');

    return await openDatabase(
      path,
      version: 2, // Naikkan versi DB untuk trigger upgrade
      onCreate: _onCreate,
      // onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        province TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS provinces (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
  CREATE TABLE IF NOT EXISTS stocks (
    kode TEXT,
    nama TEXT NOT NULL,
    unitjual TEXT,
    unit1 TEXT,
    unit1angka INTEGER,
    unit2 TEXT,
    unit2angka INTEGER,
    unit3 TEXT,
    unit3angka INTEGER,
    unit4 TEXT,
    unit4angka INTEGER,
    unit5 TEXT,
    unit5angka INTEGER,
    qty INTEGER,
    harga REAL,
    alias TEXT,
    harga_min REAL,
    no_canvaser TEXT,
    nourut_canvaser INTEGER,
    no_so TEXT,
    nourut_so INTEGER,
    service INTEGER,
    custcode TEXT,
    bonus INTEGER,
    salesman TEXT,
    seqtime INTEGER,
    PRIMARY KEY (kode, no_canvaser, nourut_canvaser)
  )
''');

    await db.execute('''
  CREATE TABLE customers (
    kode TEXT PRIMARY KEY,
    nama TEXT,
    telepon TEXT,
    telepon2 TEXT,
    nohp TEXT,
    kota TEXT,
    provinsi TEXT,
    kecamatan TEXT,
    alamat TEXT,
    alamat2 TEXT,
    alamatgudang TEXT,
    no_so TEXT,
    asal TEXT,
    tujuan TEXT,
    ongkos REAL,
    nik TEXT,
    type_unit TEXT,
    rangka TEXT,
    mesin TEXT,
    status INTEGER,
    number INTEGER
  )
''');
  }

  Future<void> fetchAndStoreCities() async {
    final response = await http.post(
      Uri.parse('${AppConfig.BASE_URL}/master/city'),
      headers: await AppConfig.getHeaders(),
    );

    if (response.statusCode == 200) {
      final body = json.decode(response.body);
      if (body['result'] == true && body['data'] is List) {
        final db = await database;
        final Batch batch = db.batch();
        for (var item in body['data']) {
          final city = City.fromJson(item);
          batch.insert(
            'cities',
            city.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
        print("Cities berhasil disimpan.");
      }
    } else {
      print("Gagal ambil cities: ${response.body}");
    }
  }

  Future<void> fetchAndStoreProvinces() async {
    final response = await http.post(
      Uri.parse('${AppConfig.BASE_URL}/master/province'),
      headers: await AppConfig.getHeaders(),
    );

    if (response.statusCode == 200) {
      final body = json.decode(response.body);
      if (body['result'] == true && body['data'] is List) {
        final db = await database;
        final Batch batch = db.batch();
        for (var item in body['data']) {
          final province = Province.fromJson(item);
          batch.insert(
            'provinces',
            province.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
        print("Provinces berhasil disimpan.");
      }
    } else {
      print("Gagal ambil provinces: ${response.body}");
    }
  }

  Future<void> fetchAndStoreStocks() async {
    final response = await http.post(
      Uri.parse('${AppConfig.BASE_URL}/master/stock'),
      headers: await AppConfig.getHeaders(),
    );

    if (response.statusCode == 200) {
      final body = json.decode(response.body);
      if (body['result'] == true && body['data'] is List) {
        clearStocksTable();
        final db = await database;
        final Batch batch = db.batch();
        for (var item in body['data']) {
          batch.insert(
            'stocks',
            {
              'kode': item['kode'],
              'nama': item['nama'],
              'unitjual': item['unitjual'],
              'unit1': item['unit1'],
              'unit1angka': item['unit1angka'],
              'unit2': item['unit2'],
              'unit2angka': item['unit2angka'],
              'unit3': item['unit3'],
              'unit3angka': item['unit3angka'],
              'unit4': item['unit4'],
              'unit4angka': item['unit4angka'],
              'unit5': item['unit5'],
              'unit5angka': item['unit5angka'],
              'qty': item['qty'],
              'harga': item['harga'],
              'alias': item['alias'],
              'harga_min': item['harga_min'],
              'no_canvaser': item['no_canvaser'],
              'nourut_canvaser': item['nourut_canvaser'],
              'no_so': item['no_so'],
              'nourut_so': item['nourut_so'],
              'service': item['service'] == true ? 1 : 0,
              'custcode': item['custcode'],
              'bonus': item['bonus'] == true ? 1 : 0,
              'salesman': item['salesman'],
              'seqtime': item['seqtime']
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        await batch.commit(noResult: true);
        print("Stocks berhasil disimpan.");
      }
    } else {
      print("Gagal ambil stocks: ${response.body}");
    }
  }

  Future<void> fetchAndStoreCustomers() async {
    final response = await http.post(
      Uri.parse('${AppConfig.BASE_URL}/master/customer'),
      headers: await AppConfig.getHeaders(),
      body: jsonEncode({"number": 0}),
    );

    print('cek : ${response.body}');

    if (response.statusCode == 200) {
      final body = json.decode(response.body);

      if (body['result'] == true && body['data'] is List) {
        clearCustomersTable();
        final db = await database;
        final Batch batch = db.batch();

        for (var item in body['data']) {
          final customer = CustomerModel.fromJson(item);
          batch.insert(
            'customers',
            customer.toMap(),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        await batch.commit(noResult: true);
        print("Customer berhasil disimpan: ${body['data'].length} data.");
      } else {
        print("Gagal parsing data customer: ${body}");
      }
    } else {
      print("Gagal ambil customer: ${response.body}");
    }
  }

  Future<bool> checkSavedCities() async {
    final db = await database;
    final List<Map<String, dynamic>> cities = await db.query('cities');
    print("Total Cities: ${cities.length}");
    for (var city in cities) {
      print("City: ${city['name']} - Province: ${city['province']}");
    }
    return cities.isNotEmpty;
  }

  Future<bool> checkSavedProvinces() async {
    final db = await database;
    final List<Map<String, dynamic>> provinces = await db.query('provinces');
    print("Total Provinces: ${provinces.length}");
    for (var province in provinces) {
      print("Province: ${province['name']}");
    }
    return provinces.isNotEmpty;
  }

  Future<void> checkSavedStocks() async {
    final db = await database;
    final List<Map<String, dynamic>> stocks = await db.query('stocks');
    print("Total Stocks: ${stocks.length}");
    for (var stock in stocks) {
      print(
          "Kode: ${stock['kode']}, Nama: ${stock['nama']}, Harga: ${stock['harga']}");
    }
  }

  Future<void> checkSavedCustomers() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('customers');
    for (var customer in maps) {
      print("Kode: ${customer['kode']}, Nama: ${customer['nama']}");
    }
    if (maps.isNotEmpty) {
      print("Jumlah data customer tersimpan: ${maps.length}");
    } else {
      print("Belum ada data customer tersimpan.");
    }
  }

  Future<List<City>> getCities() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('cities');
    return maps.map((map) => City.fromMap(map)).toList();
  }

  Future<List<Province>> getProvinces() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('provinces');
    return maps.map((map) => Province.fromMap(map)).toList();
  }

  Future<List<CustomerModel>> getCustomers() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('customers');

    return List.generate(maps.length, (i) {
      return CustomerModel.fromMap(maps[i]);
    });
  }

  Future<List<Stock>> getStocks() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('stocks');

    return List.generate(maps.length, (i) {
      return Stock.fromMap(maps[i]);
    });
  }

  //  Method Customer
  Future<void> clearStocksTable() async {
    final db = await database;
    await db.delete('stocks');
  }

  //  Method Customer
  Future<void> clearCustomersTable() async {
    final db = await database;
    await db.delete('customers');
  }

  Future<int> getLastCustomerNumber() async {
    final db = await database;
    final result =
        await db.rawQuery('SELECT MAX(number) as max_number FROM customers');
    return result.first['max_number'] != null
        ? result.first['max_number'] as int
        : 0;
  }

  Future<void> insertCustomer(Customer customer) async {
    final db = await database;
    await db.insert(
      'customers',
      customer.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<OrderHistory>> fetchOrderHistory(
      {DateTime? dari, DateTime? sampai}) async {
    final uri = Uri.parse('${AppConfig.BASE_URL}/order');
    final headers = {
      'Content-Type': 'application/json',
      ...await AppConfig.getHeaders(),
    };

    final body = {
      "tanggal": [
        (dari ?? DateTime.now().subtract(const Duration(days: 7)))
            .toIso8601String()
            .split('T')
            .first,
        (sampai ?? DateTime.now()).toIso8601String().split('T').first,
      ]
    };

    final response = await http.post(
      uri,
      headers: headers,
      body: jsonEncode(body),
    );

    print(response.body);

    if (response.statusCode == 200) {
      final body = json.decode(response.body);
      final data = body['data'];

      if (body['result'] == true && data is List) {
        return data.map((item) => OrderHistory.fromJson(item)).toList();
      } else {
        throw ("Data kosong atau format tidak sesuai");
      }
    } else {
      throw ("Gagal fetch data: ${response.statusCode}");
    }
  }

  static Future<Map<String, dynamic>> addCustomer(
      Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('${AppConfig.BASE_URL}/master/customer_add'),
      headers: {
        'Content-Type': 'application/json',
        ...await AppConfig.getHeaders(),
      },
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      final result = json.decode(response.body);

      if (result['result'] == true) {
        final db = DatabaseHelper();
        final lastNumber = await db.getLastCustomerNumber();

        final customer = Customer(
          kode: data['kode'] ?? '',
          nama: data['nama']!,
          telepon: data['telepon'] ?? '',
          kota: data['kota']!,
          provinsi: data['provinsi']!,
          kecamatan: data['kecamatan'] ?? '',
          alamat: data['alamat']!,
          alamatGudang: data['alamatgudang'] ?? '',
          nik: data['nik'] ?? '',
          number: lastNumber + 1,
          type_unit: data['type_unit'] ?? '',
          rangka: data['rangka'] ?? '',
          mesin: data['mesin'] ?? '',
        );

        await db.insertCustomer(customer);

        return {
          'success': true,
          'message': 'Customer berhasil ditambahkan!',
        };
      } else {
        return {
          'success': false,
          'message': result['message'] ?? 'Gagal menambah customer.',
        };
      }
    } else {
      return {
        'success': false,
        'message': 'Gagal menghubungi server: ${response.statusCode}',
      };
    }
  }

  static Future<Map<String, dynamic>> submitOrder({
    required Map<String, dynamic> header,
    required List<Map<String, dynamic>> detail,
  }) async {
    final uri = Uri.parse('${AppConfig.BASE_URL}/order/set');

    //Print data sebelum dikirim
    print('====== DEBUG ORDER INPUT ======');
    print('Header: ${jsonEncode(header)}');
    print('Detail: ${jsonEncode(detail)}');
    print('================================');

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        ...await AppConfig.getHeaders(),
      },
      body: json.encode({'header': header, 'detail': detail}),
    );

    // Print response dari server
    print('====== DEBUG ORDER RESPONSE ======');
    print('Status Code: ${response.statusCode}');
    print('Body: ${response.body}');
    print('=================================');

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Gagal kirim order: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> getOrderDetail(String nobukti) async {
    try {
      final url = Uri.parse('${AppConfig.BASE_URL}/order/$nobukti');
      final headers = {
        'Content-Type': 'application/json',
        ...await AppConfig.getHeaders(),
      };

      final response = await http.post(url, headers: headers);

      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        return {
          'success': true,
          'data': body['data'],
        };
      } else {
        return {
          'success': false,
          'message': 'Gagal memuat data (${response.statusCode})',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Terjadi kesalahan: $e',
      };
    }
  }
}
