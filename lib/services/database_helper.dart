import 'dart:io';
import 'dart:typed_data';

import 'package:canvas/app_config.dart';
import 'package:canvas/data_model/OrderHistory.dart';
import 'package:canvas/data_model/customer.dart';
import 'package:canvas/data_model/city.dart';
import 'package:canvas/data_model/customer_model.dart';
import 'package:canvas/data_model/district.dart';
import 'package:canvas/data_model/province.dart';
import 'package:canvas/data_model/village.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:canvas/data_model/stock.dart';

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
      version: 11,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 10) {
      await _ensureMasterColumns(db);
    }
    // v11: data lama kecamatan/kelurahan menyimpan `kota`/`district` sebagai
    // NAMA, sedangkan sekarang server memakai KODE. Karena `modified` server
    // tidak berubah, download di-skip dan data lama nyangkut → dropdown
    // kecamatan/kelurahan kosong. Kosongkan tabel + meta-nya supaya login
    // berikutnya mengunduh ulang dengan basis kode yang benar.
    if (oldVersion < 11) {
      await db.delete('districts');
      await db.delete('villages');
      await db.delete('master_meta',
          where: 'name IN (?, ?)', whereArgs: ['districts', 'villages']);
    }
  }

  Future<void> _ensureIndexes(Database db) async {
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_cities_province ON cities(province COLLATE NOCASE)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_districts_kota ON districts(kota COLLATE NOCASE)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_villages_district ON villages(district COLLATE NOCASE)');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT,
        name TEXT NOT NULL,
        province TEXT NOT NULL,
        modified TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS provinces (
        id INTEGER PRIMARY KEY,
        code TEXT,
        name TEXT NOT NULL,
        modified TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS master_meta (
        name TEXT PRIMARY KEY,
        modified TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS districts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT,
        name TEXT NOT NULL,
        kota TEXT,
        modified TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS villages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT,
        name TEXT NOT NULL,
        district TEXT,
        modified TEXT NOT NULL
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
    kelurahan TEXT,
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

    await _ensureIndexes(db);
  }

  Future<void> _ensureCustomerColumns(Database db) async {
    final customerTables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='customers'",
    );

    if (customerTables.isEmpty) {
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
          kelurahan TEXT,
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
      return;
    }

    final customerColumns = await db.rawQuery("PRAGMA table_info(customers)");
    final hasKelurahan = customerColumns.any((column) => column['name'] == 'kelurahan');
    if (!hasKelurahan) {
      await db.execute('ALTER TABLE customers ADD COLUMN kelurahan TEXT');
    }
  }

  Future<void> _ensureMasterColumns(Database db) async {
    await _ensureCustomerColumns(db);

    await db.execute('''
      CREATE TABLE IF NOT EXISTS master_meta (
        name TEXT PRIMARY KEY,
        modified TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS districts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        kota TEXT,
        modified TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS villages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        district TEXT,
        modified TEXT NOT NULL
      )
    ''');

    final cityColumns = await db.rawQuery("PRAGMA table_info(cities)");
    final hasCityModified = cityColumns.any((column) => column['name'] == 'modified');
    if (!hasCityModified) {
      await db.execute('ALTER TABLE cities ADD COLUMN modified TEXT');
    }
    final hasCityCode = cityColumns.any((column) => column['name'] == 'code');
    if (!hasCityCode) {
      await db.execute('ALTER TABLE cities ADD COLUMN code TEXT');
    }

    final provinceColumns = await db.rawQuery("PRAGMA table_info(provinces)");
    final hasProvinceModified = provinceColumns.any((column) => column['name'] == 'modified');
    if (!hasProvinceModified) {
      await db.execute('ALTER TABLE provinces ADD COLUMN modified TEXT');
    }
    final hasProvinceCode = provinceColumns.any((column) => column['name'] == 'code');
    if (!hasProvinceCode) {
      await db.execute('ALTER TABLE provinces ADD COLUMN code TEXT');
    }

    final districtColumns = await db.rawQuery("PRAGMA table_info(districts)");
    final hasDistrictModified = districtColumns.any((column) => column['name'] == 'modified');
    if (!hasDistrictModified) {
      await db.execute('ALTER TABLE districts ADD COLUMN modified TEXT');
    }
    final hasDistrictKota = districtColumns.any((column) => column['name'] == 'kota');
    if (!hasDistrictKota) {
      await db.execute('ALTER TABLE districts ADD COLUMN kota TEXT');
    }
    final hasDistrictCode = districtColumns.any((column) => column['name'] == 'code');
    if (!hasDistrictCode) {
      await db.execute('ALTER TABLE districts ADD COLUMN code TEXT');
    }

    final villageColumns = await db.rawQuery("PRAGMA table_info(villages)");
    final hasVillageModified = villageColumns.any((column) => column['name'] == 'modified');
    if (!hasVillageModified) {
      await db.execute('ALTER TABLE villages ADD COLUMN modified TEXT');
    }
    final hasVillageCode = villageColumns.any((column) => column['name'] == 'code');
    if (!hasVillageCode) {
      await db.execute('ALTER TABLE villages ADD COLUMN code TEXT');
    }

    await _ensureIndexes(db);
  }

  static bool shouldUpdateMasterData(String? localModified, String? serverModified) {
    if (serverModified == null || serverModified.isEmpty) {
      return true;
    }
    if (localModified == null || localModified.isEmpty) {
      return true;
    }
    return localModified != serverModified;
  }

  /// Ambil timestamp `modified` dataset yang tersimpan (per-dataset, bukan per-baris).
  Future<String?> _getStoredModified(String key) async {
    final db = await database;
    await _ensureMasterColumns(db);
    final rows = await db.query(
      'master_meta',
      columns: ['modified'],
      where: 'name = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['modified']?.toString();
  }

  /// Simpan timestamp `modified` dataset setelah berhasil di-download.
  Future<void> _setStoredModified(String key, String? modified) async {
    final db = await database;
    await _ensureMasterColumns(db);
    await db.insert(
      'master_meta',
      {'name': key, 'modified': modified},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> fetchAndStoreCities() async {
    await _fetchAndStoreMaster(
      endpoint: '/master/city',
      table: 'cities',
      metaKey: 'cities',
      toMap: (item, serverModified) =>
          (City.fromJson(item)..modified = serverModified).toMap(),
    );
  }

  Future<void> fetchAndStoreProvinces() async {
    await _fetchAndStoreMaster(
      endpoint: '/master/province',
      table: 'provinces',
      metaKey: 'provinces',
      toMap: (item, serverModified) =>
          (Province.fromJson(item)..modified = serverModified).toMap(),
    );
  }

  Future<void> fetchAndStoreDistricts() async {
    await _fetchAndStoreMaster(
      endpoint: '/master/kecamatan',
      table: 'districts',
      metaKey: 'districts',
      toMap: (item, serverModified) =>
          (District.fromJson(item)..modified = serverModified).toMap(),
    );
  }

  Future<void> fetchAndStoreVillages() async {
    await _fetchAndStoreMaster(
      endpoint: '/master/kelurahan',
      table: 'villages',
      metaKey: 'villages',
      toMap: (item, serverModified) =>
          (Village.fromJson(item)..modified = serverModified).toMap(),
    );
  }

  /// Fetch data master (provinsi/kota/kecamatan/kelurahan) lalu simpan ke local.
  ///
  /// `modified` dibaca dari level atas response (bukan per-item). Kalau `modified`
  /// server sama dengan yang tersimpan DAN data lokal masih ada, download di-skip
  /// dan data lokal dipertahankan — jadi tidak unduh/tulis ulang tiap login.
  Future<void> _fetchAndStoreMaster({
    required String endpoint,
    required String table,
    required String metaKey,
    required Map<String, dynamic> Function(
            Map<String, dynamic> item, String? serverModified)
        toMap,
  }) async {
    final db = await database;
    await _ensureMasterColumns(db);

    final response = await http.post(
      Uri.parse('${AppConfig.BASE_URL}$endpoint'),
      headers: await AppConfig.getHeaders(),
    );

    if (response.statusCode != 200) {
      print('Gagal ambil $table: ${response.body}');
      return;
    }

    print('Response $table: ${response.body}');

    final body = json.decode(response.body);
    if (body['result'] != true || body['data'] is! List) {
      print('Format data $table tidak sesuai: $body');
      return;
    }

    final serverModified = body['modified']?.toString();
    final localModified = await _getStoredModified(metaKey);
    final existing = await db.query(table, limit: 1);

    if (existing.isNotEmpty &&
        !shouldUpdateMasterData(localModified, serverModified)) {
      print('$table tidak perlu diupdate (modified sama: $serverModified).');
      return;
    }

    await db.delete(table);
    final Batch batch = db.batch();
    for (final item in body['data']) {
      if (item is! Map<String, dynamic>) continue;
      batch.insert(
        table,
        toMap(item, serverModified),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
    await _setStoredModified(metaKey, serverModified);
    print('$table berhasil disimpan (${body['data'].length} data).');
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

  Future<List<District>> getDistricts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('districts');
    return maps.map((map) => District.fromMap(map)).toList();
  }

  Future<List<Village>> getVillages() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('villages');
    return maps.map((map) => Village.fromMap(map)).toList();
  }

  /// Ambil kecamatan untuk 1 kota saja (hindari muat seluruh tabel districts).
  /// Ambil kecamatan untuk 1 kota — difilter pakai KODE kota (kolom `kota`).
  Future<List<District>> getDistrictsByCity(String code) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'districts',
      where: 'kota = ? COLLATE NOCASE',
      whereArgs: [code],
    );
    return maps.map((map) => District.fromMap(map)).toList();
  }

  /// Ambil kota untuk 1 provinsi — difilter pakai KODE provinsi (kolom `province`).
  Future<List<City>> getCitiesByProvince(String provinceCode) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'cities',
      where: 'province = ? COLLATE NOCASE',
      whereArgs: [provinceCode],
    );
    return maps.map((map) => City.fromMap(map)).toList();
  }

  /// Ambil kelurahan untuk 1 kecamatan — difilter pakai KODE kecamatan (kolom `district`).
  Future<List<Village>> getVillagesByDistrict(String districtCode) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'villages',
      where: 'district = ? COLLATE NOCASE',
      whereArgs: [districtCode],
    );
    return maps.map((map) => Village.fromMap(map)).toList();
  }

  Future<List<CustomerModel>> getCustomers() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('customers');

    return List.generate(maps.length, (i) {
      return CustomerModel.fromMap(maps[i]);
    });
  }

  Future<String?> fetchCustomerCode(String province, String city) async {
    try {
      final uri = Uri.parse('${AppConfig.BASE_URL}/master/customer_code');
      final headers = await AppConfig.getHeaders();
      final body = jsonEncode({
        'provinsi': province,
        'kota': city,
      });

      final response = await http.post(uri, headers: headers, body: body);
      if (response.statusCode != 200) {
        print(
            'Gagal ambil customer_code: ${response.statusCode} ${response.body}');
        return null;
      }

      final decoded = json.decode(response.body);
      if (decoded is! Map || decoded['result'] != true) {
        print('customer_code API gagal: $decoded');
        return null;
      }

      final data = decoded['data'];
      if (data == null) return null;

      if (data is String) return data.trim();
      if (data is Map) {
        final code = data['kode'] ?? data['customer_code'] ?? data.values.firstWhere(
            (element) => element is String,
            orElse: () => null);
        return code?.toString().trim();
      }
      if (data is List && data.isNotEmpty) {
        final first = data.first;
        if (first is String) return first.trim();
        if (first is Map) {
          final code = first['kode'] ?? first['customer_code'] ?? first.values.firstWhere(
              (element) => element is String,
              orElse: () => null);
          return code?.toString().trim();
        }
      }
      return null;
    } catch (e) {
      print('Error fetchCustomerCode: $e');
      return null;
    }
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

  // Clear cities table
  Future<void> clearCitiesTable() async {
    final db = await database;
    await db.delete('cities');
  }

  // Clear provinces table
  Future<void> clearProvincesTable() async {
    final db = await database;
    await db.delete('provinces');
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

  print('Response body: ${response.body}');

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
          kelurahan: data['kelurahan'] ?? '',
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
