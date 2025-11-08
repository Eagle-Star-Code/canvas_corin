import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:service/data_model/customer.dart';
import 'package:service/screens/view/home_page.dart';
import 'package:service/services/database_helper.dart';
import 'package:service/data_model/province.dart';
import 'package:service/data_model/city.dart';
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
    'type_unit': TextEditingController(),
    'rangka': TextEditingController(),
    'mesin': TextEditingController(),
  };

  final TextEditingController _searchController = TextEditingController();
  Province? _selectedProvince;
  City? _selectedCity;
  List<Province> _provinces = [];
  List<City> _allCities = [];
  List<City> _filteredCities = [];
  String? _salesCode;
  bool _loading = false;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadProvinceCity();
    _loadSalesCode();
  }

  Future<void> _loadProvinceCity() async {
    final db = DatabaseHelper();
    final provinces = await db.getProvinces();
    final cities = await db.getCities();
    setState(() {
      _provinces = provinces;
      _allCities = cities;
    });
  }

  void _filterCitiesByProvince(String provinceName) {
    _searchController.clear();
    final filtered = _allCities
        .where((city) =>
            city.province?.toLowerCase() == provinceName.toLowerCase())
        .toList();
    setState(() {
      _filteredCities = filtered;
      _selectedCity = null;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() ||
        _selectedProvince == null ||
        _selectedCity == null) {
      _showError("Provinsi dan Kota wajib dipilih");
      return;
    }

    setState(() => _isSubmitting = true);

    final data = _controllers
        .map((key, controller) => MapEntry(key, controller.text.trim()));

    data['provinsi'] = _selectedProvince?.name ?? '';
    data['kota'] = _selectedCity?.name ?? '';
    data['nama'] = data['custname'] ?? '';
    final kodeBaru = generateCustomerCode();
    data['kode'] = kodeBaru;

    print("Kode Pelanggan Baru: $kodeBaru"); // debugging
    print("Kode Pelanggan Baru: $data"); // debugging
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
            .checkSavedStocks()
            .then((c) => _loadProvinceCity().then((d) {
                  Fluttertoast.showToast(
                      msg: "Data berhasil diperbarui.", timeInSecForIosWeb: 5);
                  setState(() {
                    _loading = false;
                  });
                }))));
  }

  String generateCustomerCode() {
    final now = DateTime.now();
    final formatted =
        "${now.year.toString().substring(2)}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}"
        "${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}";

    return "${_salesCode ?? 'UNKNOWN'}-$formatted";
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(message), backgroundColor: const Color(0xffFB0202)),
    );
  }

  Widget _buildTextField(String key, {String? label, bool multiline = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: _controllers[key],
        maxLines: multiline ? null : 1,
        decoration: InputDecoration(
          labelText: label ?? key, // ← kalau ada label custom, pakai itu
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
              ['telepon', 'alamat', 'kecamatan'].contains(key)) {
            return 'Wajib diisi';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildProvinceCityDropdown() {
    return Column(
      children: [
        DropdownButtonFormField<Province>(
          isExpanded: true,
          decoration: InputDecoration(
            labelText: 'pilih provinsi',
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          value: _selectedProvince,
          items: _provinces.map((province) {
            return DropdownMenuItem(
              value: province,
              child: Text(province.name ?? ''),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedProvince = value);
              _filterCitiesByProvince(value.name ?? '');
            }
          },
        ),
        const SizedBox(height: 16),
        Autocomplete<City>(
          key: ValueKey(_selectedProvince?.name ?? 'no_province'),
          displayStringForOption: (city) => city.name ?? '',
          optionsBuilder: (textEditingValue) {
            if (textEditingValue.text == '') return _filteredCities;
            return _filteredCities.where((city) => (city.name ?? '')
                .toLowerCase()
                .contains(textEditingValue.text.toLowerCase()));
          },
          onSelected: (City selection) {
            setState(() => _selectedCity = selection);
          },
          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
            _searchController.text = _selectedCity?.name ?? '';
            return TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: _selectedProvince != null,
              decoration: InputDecoration(
                labelText: 'Cari kota',
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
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
                    child: Text(
                      "Kode: ${generateCustomerCode()}",
                      textAlign: TextAlign.left,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: Colors.black,
                      ),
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
                                          label: 'NIK (Optional)'),
                                      _buildTextField('nama',
                                          label: 'Nama Customer'),
                                      _buildTextField('telepon',
                                          label: 'Telepon'),
                                      _buildTextField('telepon2',
                                          label: 'Telepon 2 (Optional)'),
                                      _buildTextField('nohp',
                                          label: 'No. HP (Optional)'),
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
                                      _buildTextField('kecamatan',
                                          label: 'Kecamatan'),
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
                                _buildTextField('nik', label: 'NIK (Optional)'),
                                _buildTextField('nama', label: 'Nama Customer'),
                                _buildTextField('telepon', label: 'Telepon'),
                                _buildTextField('telepon2',
                                    label: 'Telepon 2 (Optional)'),
                                _buildTextField('nohp',
                                    label: 'No. HP (Optional)'),
                                _buildProvinceCityDropdown(),
                                _buildTextField('kecamatan',
                                    label: 'Kecamatan'),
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
