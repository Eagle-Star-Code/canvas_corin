import 'package:flutter_test/flutter_test.dart';
import 'package:canvas/data_model/city.dart';
import 'package:canvas/data_model/customer_model.dart';
import 'package:canvas/data_model/province.dart';
import 'package:canvas/services/database_helper.dart';

void main() {
  group('local master models', () {
    test('City.toMap includes modified value', () {
      final city = City(name: 'Jakarta', province: 'DKI Jakarta', modified: '2026-07-01');

      final map = city.toMap();

      expect(map['name'], 'Jakarta');
      expect(map['province'], 'DKI Jakarta');
      expect(map['modified'], '2026-07-01');
    });

    test('Province.toMap includes modified value', () {
      final province = Province(name: 'DKI Jakarta', modified: '2026-07-01');

      final map = province.toMap();

      expect(map['name'], 'DKI Jakarta');
      expect(map['modified'], '2026-07-01');
    });

    test('shouldUpdateMasterData returns false when modified values match', () {
      expect(
        DatabaseHelper.shouldUpdateMasterData('2026-07-01', '2026-07-01'),
        isFalse,
      );
    });

    test('shouldUpdateMasterData returns true when modified values differ', () {
      expect(
        DatabaseHelper.shouldUpdateMasterData('2026-07-01', '2026-07-02'),
        isTrue,
      );
    });

    test('shouldUpdateMasterData returns true when server modified is missing', () {
      expect(
        DatabaseHelper.shouldUpdateMasterData(null, null),
        isTrue,
      );
    });

    test('Province.fromJson supports alternate field names', () {
      final province = Province.fromJson({'nama': 'DKI Jakarta'});

      expect(province.name, 'DKI Jakarta');
    });

    test('CustomerModel.toMap includes kelurahan', () {
      final customer = CustomerModel(
        kode: 'C001',
        nama: 'Test',
        telepon: '123',
        telepon2: '',
        nohp: '',
        kota: 'Jakarta',
        provinsi: 'DKI Jakarta',
        kecamatan: 'Cilandak',
        kelurahan: 'Cipete',
        alamat: 'Alamat',
        alamatGudang: '',
        noSo: '',
        asal: '',
        tujuan: '',
        ongkos: 0,
        nik: '',
        status: 0,
        number: 0,
      );

      final map = customer.toMap();

      expect(map['kecamatan'], 'Cilandak');
      expect(map['kelurahan'], 'Cipete');
    });
  });
}
