import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:canvas/screens/view/home_page.dart';
import 'package:canvas/services/database_helper.dart';
import 'package:canvas/data_model/province.dart';
import 'package:canvas/data_model/city.dart';
import 'package:canvas/data_model/district.dart';
import 'package:canvas/data_model/village.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AddCustomerPage extends StatefulWidget {
  const AddCustomerPage({super.key});

  @override
  State<AddCustomerPage> createState() => _AddCustomerPageState();
}

class _AddCustomerPageState extends State<AddCustomerPage> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {
    'nik': TextEditingController(),
    'nama': TextEditingController(),
    'telepon': TextEditingController(),
    'telepon2': TextEditingController(),
    'nohp': TextEditingController(),
    'alamat': TextEditingController(),
    'alamat2': TextEditingController(),
    'alamatgudang': TextEditingController(),
    'kecamatan': TextEditingController(),
    'kelurahan': TextEditingController(),
    'type_unit': TextEditingController(),
    'rangka': TextEditingController(),
    'mesin': TextEditingController(),
  };

  Province? _selectedProvince;
  City? _selectedCity;
  District? _selectedDistrict;
  Village? _selectedVillage;
  List<Province> _provinces = [];
  List<City> _filteredCities = [];
  List<District> _districts = [];
  List<Village> _filteredVillages = [];
  String? _salesCode;
  String? _customerCode;
  bool _isFetchingCode = false;
  String? _customerCodeError;
  String? _lastCustomerCodeProvince;
  String? _lastCustomerCodeCity;
  bool _loading = false;
  bool _isLoadingMasters = false;
  bool _noVillageForDistrict = false;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _refreshMasterData();
    _loadSalesCode();
  }

  // Cascade: buka form → provinsi saja. Kota, kecamatan, kelurahan di-query
  // hanya setelah pilihan di atasnya dibuat.
  Future<void> _loadProvinceCity() async {
    final provinces = await DatabaseHelper().getProvinces();
    if (!mounted) return;
    setState(() {
      _provinces = provinces;
      _isLoadingMasters = false;
    });
  }

  // Kota dipilih → muat kecamatan milik kota itu saja (filter pakai KODE kota).
  Future<void> _loadDistrictsByCity(String cityCode) async {
    if (cityCode.isEmpty) return;
    final districts = await DatabaseHelper().getDistrictsByCity(cityCode);
    if (!mounted) return;
    setState(() {
      _districts = districts;
    });
  }

  // Reset semua pilihan di bawah kota. Dipanggil di dalam setState saat
  // provinsi/kota berubah supaya kecamatan & kelurahan lama tidak nyangkut.
  void _resetBelowCity() {
    _selectedDistrict = null;
    _selectedVillage = null;
    _districts = [];
    _filteredVillages = [];
    _controllers['kecamatan']?.clear();
    _controllers['kelurahan']?.clear();
    _noVillageForDistrict = false;
  }

  // Kota dipilih → reset cascade bawahnya, muat kecamatan kota itu, ambil kode.
  void _handleCitySelected(City city) {
    setState(() {
      _selectedCity = city;
      _resetBelowCity();
    });
    _loadDistrictsByCity(city.code ?? '');
    _fetchCustomerCodeIfReady();
  }

  Future<void> _filterCitiesByProvince(String provinceCode) async {
    // Reset kota + cascade SINKRON (sebelum await) supaya saat rebuild akibat
    // ganti provinsi, _selectedCity sudah null → dropdown kota tidak menunjuk
    // item lama yang sudah tidak ada di daftar baru.
    setState(() {
      _filteredCities = [];
      _selectedCity = null;
      _customerCode = null;
      _customerCodeError = null;
      _lastCustomerCodeProvince = null;
      _lastCustomerCodeCity = null;
      _resetBelowCity();
    });

    final filtered = await DatabaseHelper().getCitiesByProvince(provinceCode);
    if (!mounted) return;
    setState(() {
      _filteredCities = filtered;
    });
  }

  Future<void> _refreshMasterData() async {
    if (!mounted) return;
    setState(() => _isLoadingMasters = true);

    await _loadProvinceCity();

    final hasLocalMasterData = _provinces.isNotEmpty;

    if (hasLocalMasterData) {
      if (!mounted) return;
      setState(() => _isLoadingMasters = false);
      return;
    }

    await DatabaseHelper.instance.fetchAndStoreProvinces();
    await DatabaseHelper.instance.fetchAndStoreCities();
    await DatabaseHelper.instance.fetchAndStoreDistricts();
    await DatabaseHelper.instance.fetchAndStoreVillages();
    await _loadProvinceCity();
  }

  Future<void> _fetchCustomerCodeIfReady() async {
    if (_selectedProvince == null || _selectedCity == null) return;

    final provinceName = _selectedProvince?.name?.trim() ?? '';
    final cityName = _selectedCity?.name?.trim() ?? '';
    if (provinceName.isEmpty || cityName.isEmpty) return;

    if (provinceName == _lastCustomerCodeProvince &&
        cityName == _lastCustomerCodeCity &&
        _customerCode != null) {
      return;
    }

    setState(() {
      _isFetchingCode = true;
      _customerCodeError = null;
      _customerCode = null;
    });

    final code = await DatabaseHelper.instance.fetchCustomerCode(
      provinceName,
      cityName,
    );

    if (!mounted) return;

    setState(() {
      _isFetchingCode = false;
      _customerCode = code;
      _lastCustomerCodeProvince = provinceName;
      _lastCustomerCodeCity = cityName;
      if (code == null || code.isEmpty) {
        _customerCodeError = 'Gagal mengambil kode customer. Coba ulang.';
      }
    });
  }

  // Normalisasi nomor telepon ke format +62 (buang 0 / 62 di depan).
  String _formatPhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('62')) digits = digits.substring(2);
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.isEmpty) return '';
    return '+62$digits';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() ||
        _selectedProvince == null ||
        _selectedCity == null ||
        _selectedDistrict == null ||
        _selectedVillage == null) {
      _showError("Provinsi, Kota, Kecamatan, Kelurahan, dan Alamat wajib diisi.");
      return;
    }

    setState(() => _isSubmitting = true);

    final data = _controllers
        .map((key, controller) => MapEntry(key, controller.text.trim()));

    data['provinsi'] = _selectedProvince?.code ?? '';
    data['kota'] = _selectedCity?.code ?? '';
    data['kecamatan'] = _selectedDistrict?.code ?? '';
    data['kelurahan'] = _selectedVillage?.code ?? '';
    data['nama'] = data['nama'] ?? '';

    // Kirim nomor dengan awalan +62.
    data['telepon'] = _formatPhone(data['telepon'] ?? '');
    data['telepon2'] = _formatPhone(data['telepon2'] ?? '');
    data['nohp'] = _formatPhone(data['nohp'] ?? '');

    if (_customerCode == null || _customerCode!.isEmpty) {
      setState(() => _isSubmitting = false);
      _showError(
          "Kode customer belum tersedia. Pastikan provinsi dan kota sudah dipilih.");
      return;
    }

    data['kode'] = _customerCode!;

    print("Kode Pelanggan Baru: ${data['kode']}"); // debugging
    print("Data Pelanggan: $data"); // debugging
    final result = await DatabaseHelper.addCustomer(data);

    setState(() => _isSubmitting = false);

    if (result['success']) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => HomePage(name: '')),
          (route) => false,
        );
      }
    } else {
      _showError(result['message']);
    }
  }

  Future<void> _loadSalesCode() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('salescode');
    print("Salescode dari SharedPreferences: $savedCode");
    setState(() {
      _salesCode = savedCode ?? '';
    });
  }

  Future<void> _reloadProvinceCity() async {
    setState(() {
      _loading = true;
    });
    DatabaseHelper.instance.fetchAndStoreProvinces().then((a) => DatabaseHelper
        .instance
        .fetchAndStoreCities()
        .then((b) => DatabaseHelper.instance
            .fetchAndStoreDistricts()
            .then((c) => DatabaseHelper.instance
                .fetchAndStoreVillages()
                .then((d) => DatabaseHelper.instance
                    .checkSavedStocks()
                    .then((e) => _loadProvinceCity().then((f) {
                          Fluttertoast.showToast(
                              msg: "Data berhasil diperbarui.", timeInSecForIosWeb: 5);
                          setState(() {
                            _loading = false;
                          });
                        }))))));
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(message), backgroundColor: const Color(0xffFB0202)),
    );
  }

  Widget _buildTextField(String key,
      {String? label,
      bool multiline = false,
      bool numeric = false,
      bool phone = false}) {
    final onlyDigits = numeric || phone;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: _controllers[key],
        maxLines: multiline ? null : 1,
        keyboardType: phone
            ? TextInputType.phone
            : (numeric ? TextInputType.number : TextInputType.text),
        inputFormatters:
            onlyDigits ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(
          labelText: label ?? key, // ← kalau ada label custom, pakai itu
          prefixText: phone ? '+62 ' : null,
          labelStyle:
              const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.grey, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFFB0202), width: 1.8),
          ),
        ),
        validator: (value) {
          if ((value == null || value.isEmpty) &&
              ['nik', 'telepon', 'alamat'].contains(key)) {
            return 'Wajib diisi';
          }
          return null;
        },
      ),
    );
  }

  Future<void> _filterVillagesByDistrict(String districtCode) async {
    final filtered =
        await DatabaseHelper().getVillagesByDistrict(districtCode);
    if (!mounted) return;
    setState(() {
      _filteredVillages = filtered;
      _selectedVillage = null;
      _controllers['kelurahan']?.clear();
      _noVillageForDistrict = filtered.isEmpty;
    });
    if (filtered.isEmpty) {
      _showError(
          'Hubungi admin untuk tambah kelurahan, karena kelurahan belum terdaftar');
    }
  }

  void _handleDistrictSelection(String? value) {
    if (value == null || value.isEmpty) {
      setState(() {
        _selectedDistrict = null;
        _selectedVillage = null;
        _filteredVillages = [];
        _controllers['kecamatan']?.clear();
        _controllers['kelurahan']?.clear();
        _noVillageForDistrict = false;
      });
      return;
    }

    final selectedDistrict = _districts.firstWhere(
      (district) => district.name == value,
      orElse: () => District(name: value),
    );

    setState(() {
      _selectedDistrict = selectedDistrict;
      _controllers['kecamatan']?.text = value;
    });
    _filterVillagesByDistrict(selectedDistrict.code ?? '');
  }

  void _handleVillageSelection(String? value) {
    if (value == null || value.isEmpty) {
      setState(() {
        _selectedVillage = null;
        _controllers['kelurahan']?.clear();
      });
      return;
    }

    final selectedVillage = _filteredVillages.firstWhere(
      (village) => village.name == value,
      orElse: () => Village(name: value),
    );

    setState(() {
      _selectedVillage = selectedVillage;
      _controllers['kelurahan']?.text = value;
    });
  }

  Widget _buildDistrictVillageDropdown() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: _selectedDistrict?.name,
          decoration: InputDecoration(
            labelText: 'Pilih kecamatan',
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          items: _districts.map((district) {
            return DropdownMenuItem(
              value: district.name,
              child: Text(district.name ?? ''),
            );
          }).toList(),
          onChanged: _handleDistrictSelection,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Kecamatan wajib dipilih';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedVillage?.name,
          decoration: InputDecoration(
            labelText: 'Pilih kelurahan',
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          items: _filteredVillages.map((village) {
            return DropdownMenuItem(
              value: village.name,
              child: Text(village.name ?? ''),
            );
          }).toList(),
          onChanged: _handleVillageSelection,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Kelurahan wajib dipilih';
            }
            return null;
          },
        ),
        if (_noVillageForDistrict)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Hubungi admin untuk tambah kelurahan, karena kelurahan belum terdaftar',
                style: TextStyle(fontSize: 13, color: Color(0xffFB0202)),
              ),
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildProvinceCityDropdown() {
    return Column(
      children: [
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'pilih provinsi',
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          value: _selectedProvince?.name,
          items: [
            if (_isLoadingMasters)
              const DropdownMenuItem<String>(
                value: '__loading__',
                child: Text('Memuat data provinsi...'),
              )
            else if (_provinces.isEmpty)
              const DropdownMenuItem<String>(
                value: '__empty__',
                child: Text('Tidak ada data provinsi'),
              )
            else
              ..._provinces.map((province) {
                return DropdownMenuItem<String>(
                  value: province.name,
                  child: Text(province.name ?? ''),
                );
              }),
          ],
          onChanged: (value) {
            if (value == null || value == '__loading__' || value == '__empty__') {
              return;
            }

            final selectedProvince = _provinces.firstWhere(
              (province) => province.name == value,
              orElse: () => Province(name: value),
            );

            setState(() => _selectedProvince = selectedProvince);
            _filterCitiesByProvince(selectedProvince.code ?? '');
          },
          validator: (value) {
            if (value == null ||
                value.isEmpty ||
                value == '__loading__' ||
                value == '__empty__') {
              return 'Provinsi wajib dipilih';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          isExpanded: true,
          value: _selectedCity?.name,
          decoration: InputDecoration(
            labelText: 'Pilih kota',
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          items: _filteredCities.map((city) {
            return DropdownMenuItem<String>(
              value: city.name,
              child: Text(city.name ?? ''),
            );
          }).toList(),
          onChanged: _selectedProvince == null
              ? null
              : (value) {
                  if (value == null) return;
                  final city = _filteredCities.firstWhere(
                    (c) => c.name == value,
                    orElse: () => City(name: value),
                  );
                  _handleCitySelected(city);
                },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Kota wajib dipilih';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 600;

    return Center(
      child: SizedBox(
        width:
            isWide ? screenWidth * 0.4 : double.infinity, // 40% di layar lebar
        child: ElevatedButton.icon(
          onPressed: _isSubmitting ? null : _submit,
          icon: _isSubmitting
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save),
          label: const Text(
            'Simpan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xffAE0001),
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(
              vertical: isWide ? 20 : 18,
              horizontal: isWide ? 40 : 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 3,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
    final screenWidth = MediaQuery.of(context).size.width;
    final spacing = const SizedBox(height: 16);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            // Watermark di tengah layar
            Positioned.fill(
              child: Center(
                child: Opacity(
                  opacity: 0.2, // transparansi lebih lembut
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SizedBox(
                        width: constraints.maxWidth *
                            0.4, // lebih kecil agar elegan
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.contain,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Konten utama
            SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  const Text(
                    'Tambah Customer',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      color: Colors.blueGrey,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  // if (_salesCode != null && _salesCode!.isNotEmpty)
                          Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Kode: ${_isFetchingCode ? 'Mengambil kode...' : (_customerCode ?? 'Pilih provinsi dan kota untuk generate kode')}",
                          textAlign: TextAlign.left,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            color: Colors.black,
                          ),
                        ),
                        if (_customerCodeError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _customerCodeError!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xffFB0202),
                              ),
                            ),
                          )
                      ],
                    ),
                  ),
                  Form(
                      key: _formKey,
                      child: isLandscape && screenWidth > 700
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      _buildTextField('nik',
                                          label: 'NIK'),
                                      _buildTextField('nama',
                                          label: 'Nama Customer'),
                                      _buildTextField('telepon',
                                          label: 'Telepon', phone: true),
                                      _buildTextField('telepon2',
                                          label: 'Telepon 2 (Optional)',
                                          phone: true),
                                      _buildTextField('nohp',
                                          label: 'No. HP (Optional)',
                                          phone: true),
                                      _buildTextField('type_unit',
                                          label: 'Tipe Unit (Optional)'),
                                      _buildTextField('rangka',
                                          label: 'Rangka (Optional)'),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Expanded(
                                  child: Column(
                                    children: [
                                      _buildProvinceCityDropdown(),
                                      _buildDistrictVillageDropdown(),
                                      _buildTextField('alamat',
                                          label: 'Alamat'),
                                      _buildTextField('alamat2',
                                          label: 'Alamat 2 (Optional)'),
                                      _buildTextField('alamatgudang',
                                          label: 'Alamat Gudang (Optional)'),
                                      _buildTextField('mesin',
                                          label: 'Mesin (Optional)'),
                                      spacing,
                                      _buildSubmitButton(context),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildTextField('nik', label: 'NIK', numeric: true),
                                _buildTextField('nama', label: 'Nama Customer'),
                                _buildTextField('telepon',
                                    label: 'Telepon', phone: true),
                                _buildTextField('telepon2',
                                    label: 'Telepon 2 (Optional)', phone: true),
                                _buildTextField('nohp',
                                    label: 'No. HP (Optional)', phone: true),
                                _buildProvinceCityDropdown(),
                                _buildDistrictVillageDropdown(),
                                _buildTextField('alamat', label: 'Alamat'),
                                _buildTextField('alamat2',
                                    label: 'Alamat 2 (Optional)'),
                                _buildTextField('alamatgudang',
                                    label: 'Alamat Gudang (Optional)'),
                                _buildTextField('type_unit',
                                    label: 'Tipe Unit (Optional)'),
                                _buildTextField('rangka',
                                    label: 'Rangka (Optional)'),
                                _buildTextField('mesin',
                                    label: 'Mesin (Optional)'),
                                spacing,
                                _buildSubmitButton(context),
                              ],
                            )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
