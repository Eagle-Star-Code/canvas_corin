import 'dart:convert';
import 'dart:ffi';

import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/utils.dart';
import 'package:provider/provider.dart';
import 'package:canvas/data_model/customer.dart';
import 'package:canvas/data_model/customer_model.dart';
import 'package:canvas/data_model/stock.dart';
import 'package:canvas/providers/order_provider.dart';
import 'package:canvas/services/database_helper.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

class OrderFormPage extends StatefulWidget {
  const OrderFormPage({super.key});

  @override
  State<OrderFormPage> createState() => _OrderFormPageState();
}

class _OrderFormPageState extends State<OrderFormPage> {
  final _formKey = GlobalKey<FormState>();

  CustomerModel? _selectedCustomer;
  Stock? _selectedStock;
  List<CustomerModel> _customers = [];
  List<Stock> _stocks = [];
  final List<Map<String, dynamic>> orderItems = [];
  final latitude = 0.0;
  final longitude = 0.0;
  bool _showCustomerDetail = true; // tambahkan di state
  bool _loading = false;

  final TextEditingController stockcodeController = TextEditingController();
  final TextEditingController qtyController = TextEditingController();
  final TextEditingController discountController = TextEditingController();
  final TextEditingController discountPercentController =
      TextEditingController();
  final TextEditingController unitController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  // Tambahkan ini di dalam State class
  String? _model;
  String? _noRangka;
  String? _noMesin;
  String? _noSeri;
  String? _jamKerjaMesin;
  String? _kmMesin;
  String? _penerima;
  String? _kontrak;
  String? _keterangan;
  double? _latitude;
  double? _longitude;
  bool isGaransi = false;
  String _keteranganGaransi = '';

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Periksa apakah layanan lokasi aktif
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Layanan lokasi tidak aktif')),
      );
      return;
    }

    // Periksa izin lokasi
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Izin lokasi ditolak')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Izin lokasi ditolak permanen, buka Settings.')),
      );
      return;
    }
    final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);

    setState(() {
      _latitude = position.latitude;
      _longitude = position.longitude;
    });

    debugPrint("Lokasi saat ini: $_latitude, $_longitude");
  }

  Future<void> _loadCustomers() async {
    final db = DatabaseHelper();
    final customers = await db.getCustomers();
    print("Jumlah customer dari DB: ${customers.length}");
    setState(() {
      _customers = customers;
    });
  }

  Future<void> _reloadStock() async {
    setState(() {
      _loading = true;
    });
    DatabaseHelper.instance.fetchAndStoreStocks().then((a) => DatabaseHelper
        .instance
        .checkSavedStocks()
        .then((b) => _loadStocks().then((c) {
              Fluttertoast.showToast(
                  msg: "Data berhasil diperbarui.", timeInSecForIosWeb: 5);
              setState(() {
                _loading = false;
              });
            })));
  }

  Future<void> _reloadCustomer() async {
    setState(() {
      _loading = true;
    });
    DatabaseHelper.instance.fetchAndStoreCustomers().then((a) => DatabaseHelper
        .instance
        .checkSavedCustomers()
        .then((b) => _loadCustomers().then((c) {
              Fluttertoast.showToast(
                  msg: "Data berhasil diperbarui.", timeInSecForIosWeb: 5);
              setState(() {
                _loading = false;
              });
            })));
  }

  Future<void> _loadStocks() async {
    final db = DatabaseHelper();
    final stocks = await db.getStocks();
    print("Jumlah stock dari DB: ${stocks.length}");
    for (var s in stocks.take(5)) {
      print(
          "Stock: ${s.kode} | Nama: ${s.nama} | Harga: ${formatRupiah(s.harga)}");
    }
    setState(() {
      _stocks = stocks;
    });
  }

  Future<void> _submitOrder() async {
    if (_loading) return;
    if (_selectedCustomer == null || orderItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Pilih customer dan tambah item dulu."),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (isGaransi && _keteranganGaransi == "") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Silahkan mengisi No Garansi."),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() {
      _loading = true;
    });
    final header = {
      "custcode": _selectedCustomer!.kode,
      "total": orderItems.fold<int>(
        0,
        (sum, item) =>
            sum + ((item["qty"] as num) * (item["harga"] as num)).toInt(),
      ),
      "ongkos": 0,
      "lat": _latitude,
      "long": _longitude,
      "model": _selectedCustomer!.typeUnit,
      "norangka": _selectedCustomer!.kode,
      "nomesin": _selectedCustomer!.mesin,
      "noseri": _noSeri ?? "",
      "jamkerjamesin": _jamKerjaMesin ?? "",
      "kmmesin": _kmMesin ?? "",
      "penerima": _penerima ?? "",
      "kontrak": _kontrak ?? "",
      "keterangan": _keterangan ?? "",
      "garansi": isGaransi,
      "nogaransi": _keteranganGaransi,
    };

    try {
      final result = await DatabaseHelper.submitOrder(
        header: header,
        detail: orderItems,
      );
      setState(() {
        _loading = false;
      });

      if (!mounted) return;

      final success = result['result'] == true;
      final message = (result['message']?.isNotEmpty ?? false)
          ? result['message']
          : success
              ? 'Order berhasil dikirim!'
              : 'Gagal mengirim order.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: success ? Colors.green : Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );

      // Hapus data kalau sukses
      if (success) {
        _reloadStock();

        setState(() {
          _selectedCustomer = null;
          _selectedStock = null;
          orderItems.clear();

          // Bersihkan semua controller
          stockcodeController.clear();
          qtyController.clear();
          discountController.clear();
          discountPercentController.clear();
          unitController.clear();
          priceController.clear();
          _model = null;
          _noRangka = null;
          _noMesin = null;
          _noSeri = null;
          _jamKerjaMesin = null;
          _kmMesin = null;
          _kontrak = null;
          _penerima = null;
          _keterangan = null;
        });
      }
    } catch (e) {
      setState(() {
        _loading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim order: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String formatRupiah(num number) {
    return 'Rp.${NumberFormat('#,##0', 'id_ID').format(number)}';
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = Provider.of<OrderProvider>(context);
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
        body: Stack(children: [
      // Watermark background
      Positioned.fill(
        child: IgnorePointer(
          // supaya gak ganggu scroll/tap
          child: Center(
            child: Opacity(
              opacity: 0.1, // transparansi watermark
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                  Colors.white
                      .withOpacity(0.8), // atur supaya gak ketutup putih
                  BlendMode.modulate,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SizedBox(
                      width: constraints.maxWidth * 0.4, // kecilin proporsinya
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
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Buat Order',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.download),
                    label: const Text("Ambil Data"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      int step = 0;
                      const totalSteps = 3;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Memulai pembaruan data...")),
                      );

                      // Step 2: Stok
                      step++;
                      await showProgressDialog(
                          context, "Mengambil data stok", step, totalSteps + 1);
                      await DatabaseHelper.instance.fetchAndStoreStocks();
                      await DatabaseHelper.instance.checkSavedStocks();
                      Navigator.pop(context);

                      // Step 3: Customer
                      step++;
                      await showProgressDialog(context,
                          "Mengambil data customer", step, totalSteps + 1);
                      await DatabaseHelper.instance.fetchAndStoreCustomers();
                      await DatabaseHelper.instance.checkSavedCustomers();
                      Navigator.pop(context);

                      // Step 4: Finalisasi
                      await showProgressDialog(context, "Finalisasi data...",
                          totalSteps + 1, totalSteps + 1);
                      await Future.delayed(
                          const Duration(milliseconds: 500)); // dummy delay
                      Navigator.pop(context);

                      // Reload data ke dropdown
                      await _loadCustomers();
                      await _loadStocks();

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text("Data berhasil diperbarui.")),
                        );
                      }
                    },
                  ),
                ],
              ),

              const SizedBox(height: 24),
              DropdownSearch<CustomerModel>(
                enabled: !_loading,
                items: _customers,
                selectedItem: _selectedCustomer,
                itemAsString: (CustomerModel customer) => customer.nama,
                dropdownButtonProps: DropdownButtonProps(
                  icon: Icon(Icons.refresh),
                  onPressed: () => _reloadCustomer(),
                  isVisible: true,
                ),
                filterFn: (customer, filter) {
                  return (customer.nama
                              ?.toLowerCase()
                              .contains(filter.toLowerCase()) ??
                          false) ||
                      (customer.kode
                              ?.toLowerCase()
                              .contains(filter.toLowerCase()) ??
                          false) ||
                      (customer.kota
                              ?.toLowerCase()
                              .contains(filter.toLowerCase()) ??
                          false) ||
                      (customer.alamat
                              ?.toLowerCase()
                              .contains(filter.toLowerCase()) ??
                          false);
                },
                popupProps: PopupProps.dialog(
                  showSearchBox: true,
                  searchFieldProps: TextFieldProps(
                    decoration: InputDecoration(
                      hintText: "Cari customer",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  itemBuilder:
                      (context, CustomerModel customer, bool isSelected) {
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.red.shade400,
                        child: Text(
                          customer.nama.isNotEmpty
                              ? customer.nama[0].toUpperCase()
                              : "?",
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(
                        customer.nama,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("${customer.kode} • ${customer.kota}"),
                          Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Text(
                              customer.alamat,
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : null,
                    );
                  },
                ),
                dropdownDecoratorProps: DropDownDecoratorProps(
                  dropdownSearchDecoration: InputDecoration(
                    labelText: 'Pilih Customer',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.people),
                  ),
                ),
                onChanged: (CustomerModel? value) {
                  setState(() {
                    _selectedCustomer = value;
                  });
                },
              ),
              if (_selectedCustomer != null) ...[
                const SizedBox(height: 16),
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 3,
                  color: Colors.white,
                  shadowColor: Colors.grey.shade200,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor: Colors.red.shade400,
                              child: Text(
                                _selectedCustomer!.nama.isNotEmpty
                                    ? _selectedCustomer!.nama[0].toUpperCase()
                                    : "?",
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                _selectedCustomer!.nama,
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w700),
                              ),
                            ),

                            // Tombol expand/collapse
                            IconButton(
                              icon: Icon(
                                _showCustomerDetail
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                              ),
                              onPressed: () {
                                setState(() {
                                  _showCustomerDetail = !_showCustomerDetail;
                                });
                              },
                            )
                          ],
                        ),

                        // Konten detail bisa buka/tutup
                        AnimatedCrossFade(
                          crossFadeState: _showCustomerDetail
                              ? CrossFadeState.showFirst
                              : CrossFadeState.showSecond,
                          duration: const Duration(milliseconds: 300),
                          firstChild: LayoutBuilder(
                            builder: (context, constraints) {
                              final isWide = constraints.maxWidth >
                                  600; // landscape threshold
                              final inputWidth = isWide
                                  ? (constraints.maxWidth / 2) - 24
                                  : constraints.maxWidth;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 20),

                                  // --- Customer Info Section ---
                                  Wrap(
                                    spacing: 20,
                                    runSpacing: 12,
                                    children: [
                                      _buildDetailTile(
                                          Icons.code,
                                          "Kode",
                                          _selectedCustomer?.kode ?? "-",
                                          isWide),
                                      _buildDetailTile(
                                          Icons.phone,
                                          "Telepon",
                                          _selectedCustomer?.telepon ?? "-",
                                          isWide),
                                      _buildDetailTile(
                                          Icons.location_on,
                                          "Alamat",
                                          _selectedCustomer?.alamat ?? "-",
                                          isWide),
                                    ],
                                  ),

                                  const Divider(height: 32),

                                  // --- Editable Fields Section ---
                                  Wrap(
                                    spacing: 20,
                                    runSpacing: 16,
                                    children: [
                                      // _buildInputField(
                                      //   width: inputWidth,
                                      //   label: "Penerima",
                                      //   onChanged: (val) =>
                                      //       setState(() => _penerima = val),
                                      // ),
                                      // _buildInputField(
                                      //   width: inputWidth,
                                      //   label: "No. Kontrak",
                                      //   onChanged: (val) =>
                                      //       setState(() => _kontrak = val),
                                      // ),
                                      // Row(
                                      //   children: [
                                      //     Checkbox(
                                      //       value: isGaransi,
                                      //       onChanged: (val) => setState(() {
                                      //         isGaransi = val ?? false;
                                      //         orderItems.forEach((item) {
                                      //           item["bonus"] =
                                      //               isGaransi ? 1 : 0;
                                      //           if (isGaransi) {
                                      //             item["subtotal"] = 0;
                                      //           } else {
                                      //             final int qty =
                                      //                 item["qty"] ?? 0;
                                      //             final double harga =
                                      //                 (item["harga"] ?? 0)
                                      //                     .toDouble();
                                      //             final double discNom =
                                      //                 (item["discnom"] ?? 0)
                                      //                     .toDouble();
                                      //             final double discPct =
                                      //                 (item["disc1"] ?? 0)
                                      //                     .toDouble();
                                      //             bool isBonus =
                                      //                 (item["bonus"] ?? 0) == 1;
                                      //             final double subtotal =
                                      //                 isBonus
                                      //                     ? 0
                                      //                     : (qty * harga) -
                                      //                         discNom -
                                      //                         ((qty *
                                      //                                 harga *
                                      //                                 discPct) /
                                      //                             100);
                                      //             item["subtotal"] = subtotal;
                                      //           }
                                      //           // print(
                                      //           //     "order-items: ${jsonEncode(item)}");
                                      //         });
                                      //         // orderItems
                                      //         //     .asMap()
                                      //         //     .entries
                                      //         //     .map((entry) {
                                      //         //   final index = entry.key;
                                      //         //   final item = entry.value;
                                      //         //   item["bonus"] = isGaransi;
                                      //         //   if (isGaransi) {
                                      //         //     item["subtotal"] = 0;
                                      //         //   } else {
                                      //         //     final int qty =
                                      //         //         item["qty"] ?? 0;
                                      //         //     final double harga =
                                      //         //         (item["harga"] ?? 0)
                                      //         //             .toDouble();
                                      //         //     final double discNom =
                                      //         //         (item["discnom"] ?? 0)
                                      //         //             .toDouble();
                                      //         //     final double discPct =
                                      //         //         (item["disc1"] ?? 0)
                                      //         //             .toDouble();
                                      //         //     bool isBonus =
                                      //         //         (item["bonus"] ?? 0) == 1;
                                      //         //     final double subtotal =
                                      //         //         isBonus
                                      //         //             ? 0
                                      //         //             : (qty * harga) -
                                      //         //                 discNom -
                                      //         //                 ((qty *
                                      //         //                         harga *
                                      //         //                         discPct) /
                                      //         //                     100);
                                      //         //     item["subtotal"] = subtotal;
                                      //         //   }
                                      //         //   print(
                                      //         //       "order-items: ${jsonEncode(item)}");
                                      //         // });
                                      //         // print(
                                      //         //     "order-items: ${jsonEncode(orderItems)}");
                                      //       }),
                                      //     ),
                                      //     const Text("Garansi"),
                                      //   ],
                                      // ),
                                      // if (isGaransi)
                                      //   _buildInputField(
                                      //     width: inputWidth,
                                      //     label: "No. Garansi",
                                      //     onChanged: (val) => setState(
                                      //         () => _keteranganGaransi = val),
                                      //   ),
                                      // _buildInputField(
                                      //   width: inputWidth,
                                      //   label: "Model",
                                      //   initialValue:
                                      //       _selectedCustomer?.typeUnit ?? "",
                                      //   onChanged: (val) => setState(() {
                                      //     _selectedCustomer = _selectedCustomer!
                                      //         .copyWith(typeUnit: val);
                                      //   }),
                                      // ),
                                      // _buildInputField(
                                      //   width: inputWidth,
                                      //   label: "No. Rangka",
                                      //   initialValue:
                                      //       _selectedCustomer?.rangka ?? '',
                                      //   onChanged: (val) => setState(() {
                                      //     _selectedCustomer = _selectedCustomer!
                                      //         .copyWith(rangka: val);
                                      //   }),
                                      // ),
                                      // _buildInputField(
                                      //   width: inputWidth,
                                      //   label: "No. Mesin",
                                      //   initialValue:
                                      //       _selectedCustomer?.mesin ?? '',
                                      //   onChanged: (val) => setState(() {
                                      //     _selectedCustomer = _selectedCustomer!
                                      //         .copyWith(mesin: val);
                                      //   }),
                                      // ),
                                      // _buildInputField(
                                      //   width: inputWidth,
                                      //   label: "No. Seri",
                                      //   onChanged: (val) =>
                                      //       setState(() => _noSeri = val),
                                      // ),
                                      // _buildInputField(
                                      //     width: inputWidth,
                                      //     label: "JK. Mesin",
                                      //     onChanged: (val) => setState(
                                      //         () => _jamKerjaMesin = val),
                                      //     isNumber: true),
                                      // _buildInputField(
                                      //   width: inputWidth,
                                      //   label: "KM Mesin",
                                      //   onChanged: (val) =>
                                      //       setState(() => _kmMesin = val),
                                      //   isNumber: true,
                                      // ),
                                      _buildInputField(
                                        width: isWide
                                            ? constraints.maxWidth
                                            : inputWidth,
                                        label: "Keterangan",
                                        maxLines: 2,
                                        onChanged: (val) =>
                                            setState(() => _keterangan = val),
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                          secondChild: const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text("Tambah Item",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              DropdownSearch<Stock>(
                enabled: !_loading,
                dropdownButtonProps: DropdownButtonProps(
                  icon: Icon(Icons.refresh),
                  onPressed: () => _reloadStock(),
                  isVisible: true,
                ),
                items: _stocks,
                selectedItem: _selectedStock,
                asyncItems: (String filter) async {
                  if (_stocks.isEmpty)
                    await _loadStocks(); // ambil dari DB jika belum ada
                  return _stocks
                      .where((s) =>
                          (s.nama
                                  ?.toLowerCase()
                                  .contains(filter.toLowerCase()) ??
                              false) ||
                          (s.kode
                                  ?.toLowerCase()
                                  .contains(filter.toLowerCase()) ??
                              false))
                      .toList();
                },
                itemAsString: (Stock stock) => "${stock.kode} - ${stock.nama}",
                popupProps: PopupProps.dialog(
                  showSearchBox: true,
                  itemBuilder: (context, Stock stock, bool isSelected) {
                    String canvas = stock.noCanvaser != ""
                        ? "\r\n${stock.noCanvaser} • No. ${stock.nourutCanvaser}"
                        : "";
                    return ListTile(
                      title: Text(stock.nama),
                      subtitle: Text(
                          "Kode: ${stock.kode} • Harga: ${formatRupiah(stock.harga)} $canvas"),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : null,
                    );
                  },
                ),
                dropdownDecoratorProps: DropDownDecoratorProps(
                  dropdownSearchDecoration: InputDecoration(
                    labelText: 'Pilih Stock',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.inventory),
                  ),
                ),
                onChanged: (Stock? value) {
                  if (value == null) return;

                  var added = orderItems.firstWhereOrNull((r) =>
                      (r["stockcode"] ?? "") == value.kode &&
                      (r["nokanvas"] ?? "") == value.noCanvaser &&
                      (r["nourutkanvas"] ?? 0) == value.nourutCanvaser);
                  if (added != null) {
                    String canvas = value.noCanvaser == ""
                        ? ""
                        : "\r\n${value.noCanvaser} • No. ${value.nourutCanvaser}";
                    Fluttertoast.showToast(
                        msg:
                            "${value.kode} - ${value.nama}$canvas\r\ntelah terdaftar",
                        timeInSecForIosWeb: 5);
                    return;
                  }
                  bool isBonus = isGaransi;
                  // Isi default
                  _selectedStock = value;
                  stockcodeController.text = value.kode;
                  priceController.text = ((value.harga > 0)
                      ? value.harga.toStringAsFixed(0)
                      : "0");
                  unitController.text = value.unitjual;
                  qtyController.text = "1";
                  discountController.text = "0";
                  discountPercentController.text = "0";

                  // print("order-items: ${jsonEncode(orderItems)}");

                  showDialog(
                    context: context,
                    builder: (ctx) {
                      return StatefulBuilder(
                        builder: (ctx, setDialogState) {
                          // Semua parsing diubah ke double agar tidak salah
                          int qty = int.tryParse(qtyController.text) ?? 0;
                          double harga =
                              double.tryParse(priceController.text) ?? 0.0;
                          double discNom =
                              double.tryParse(discountController.text) ?? 0.0;
                          double discPct =
                              double.tryParse(discountPercentController.text) ??
                                  0.0;

                          double subtotal = isBonus
                              ? 0
                              : (qty * harga) -
                                  discNom -
                                  ((qty * harga * discPct) / 100);
                          return AlertDialog(
                            title: const Text("Detail Barang"),
                            content: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Kode Sediaan: ${value.kode}"),
                                  Text("Nama Sediaan: ${value.nama}"),
                                  const SizedBox(height: 8),
                                  Text(
                                    value.noCanvaser == ""
                                        ? "[Service]"
                                        : "${value.noCanvaser} • No. ${value.nourutCanvaser}",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          controller: qtyController,
                                          decoration: const InputDecoration(
                                              labelText: "Qty"),
                                          keyboardType: TextInputType.number,
                                          onChanged: (_) =>
                                              setDialogState(() {}),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text("Sisa Qty: ${value.qty}"),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    readOnly: true,
                                    controller: priceController,
                                    decoration: const InputDecoration(
                                        labelText: "Harga Sediaan (Rp)"),
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setDialogState(() {}),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          readOnly: isBonus,
                                          controller: discountPercentController,
                                          decoration: const InputDecoration(
                                              labelText: "Discount (%)"),
                                          keyboardType: TextInputType.number,
                                          onChanged: (_) =>
                                              setDialogState(() {}),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: TextFormField(
                                          readOnly: isBonus,
                                          controller: discountController,
                                          decoration: const InputDecoration(
                                              labelText: "Discount (Rp)"),
                                          keyboardType: TextInputType.number,
                                          onChanged: (_) =>
                                              setDialogState(() {}),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      isGaransi
                                          ? Icon(Icons.check_box,
                                              color: Colors.deepPurple)
                                          : Checkbox(
                                              value: isBonus,
                                              onChanged: (val) =>
                                                  setDialogState(() =>
                                                      isBonus = val ?? false),
                                            ),
                                      const Text("Bonus"),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "S. Total Sediaan: ${isBonus ? "Rp.0" : formatRupiah(subtotal)}",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            actions: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green),
                                onPressed: () {
                                  if (qty > value.qty && !value.service) {
                                    Fluttertoast.showToast(
                                        msg: "Tidak boleh melebihi Sisa Qty",
                                        timeInSecForIosWeb: 5);
                                  } else {
                                    // Gunakan setState milik halaman utama
                                    setState(() {
                                      orderItems.add({
                                        "stockcode": value.kode,
                                        "nama": value.nama,
                                        "qty": qty,
                                        "harga": harga,
                                        "disc1": discPct,
                                        "discnom": discNom,
                                        "bonus": isBonus ? 1 : 0,
                                        "subtotal": subtotal,
                                        "unit": value.unitjual,
                                        "nourut": orderItems.length + 1,
                                        "nourutkanvas": value.nourutCanvaser,
                                        "nokanvas": value.noCanvaser,
                                        "qty_max": value.qty,
                                        "service": value.service
                                      });
                                    });
                                    Navigator.pop(ctx);
                                  }
                                },
                                icon: const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  "KONFIRMASI",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red),
                                onPressed: () => Navigator.pop(ctx),
                                icon: const Icon(
                                  Icons.close,
                                  color: Colors.white,
                                ),
                                label: const Text(
                                  "BATAL",
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 24),
              // Tampilkan daftar item yang sudah ditambahkan
              if (orderItems.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  "Daftar Item",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 8),

                if (isLandscape)
                  // === TAMPILAN TABLE ===
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text("No")),
                        DataColumn(label: Text("Kode")),
                        DataColumn(label: Text("Nama Barang")),
                        DataColumn(label: Text("Qty")),
                        DataColumn(label: Text("Harga")),
                        DataColumn(label: Text("Disc Rp")),
                        DataColumn(label: Text("Disc %")),
                        DataColumn(label: Text("Sub Total")),
                        DataColumn(label: Text("Aksi")),
                      ],
                      rows: orderItems.asMap().entries.map((entry) {
                        final index = entry.key;
                        final item = entry.value;

                        final int qty = item["qty"] ?? 0;
                        final double harga = (item["harga"] ?? 0).toDouble();
                        final double discNom =
                            (item["discnom"] ?? 0).toDouble();
                        final double discPct = (item["disc1"] ?? 0).toDouble();
                        bool isBonus = (item["bonus"] ?? 0) == 1;
                        final double subtotal = isBonus
                            ? 0
                            : (qty * harga) -
                                discNom -
                                ((qty * harga * discPct) / 100);

                        return DataRow(
                          cells: [
                            DataCell(Text("${index + 1}")),
                            DataCell(Text(item["stockcode"] ?? "")),
                            DataCell(Text(item["nama"] ?? "")),
                            DataCell(Text("$qty x ${item["unit"] ?? ""}")),
                            DataCell(Text("Rp ${harga.toStringAsFixed(0)}")),
                            DataCell(Text("Rp ${discNom.toStringAsFixed(0)}")),
                            DataCell(Text("${discPct.toStringAsFixed(0)}%")),
                            DataCell(Text("Rp ${subtotal.toStringAsFixed(0)}")),
                            DataCell(
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit,
                                        color: Colors.orange),
                                    tooltip: "Edit",
                                    onPressed: () async {
                                      final result = await showDialog<
                                          Map<String, dynamic>>(
                                        context: context,
                                        builder: (ctx) {
                                          final qtyController =
                                              TextEditingController(
                                                  text: qty.toString());
                                          final priceController =
                                              TextEditingController(
                                                  text: harga.toString());
                                          final discountController =
                                              TextEditingController(
                                                  text: discNom.toString());
                                          final discountPercentController =
                                              TextEditingController(
                                                  text: discPct.toString());

                                          return StatefulBuilder(
                                            builder: (ctx, setDialogState) {
                                              int q = int.tryParse(
                                                      qtyController.text) ??
                                                  0;
                                              double h = double.tryParse(
                                                      priceController.text) ??
                                                  0;
                                              double dNom = double.tryParse(
                                                      discountController
                                                          .text) ??
                                                  0;
                                              double dPct = double.tryParse(
                                                      discountPercentController
                                                          .text) ??
                                                  0;
                                              // print("what? $isBonus");
                                              double sub = isBonus
                                                  ? 0
                                                  : (q * h) -
                                                      dNom -
                                                      ((q * h * dPct) / 100);

                                              return AlertDialog(
                                                title: const Text("Edit"),
                                                content: SingleChildScrollView(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                          "Kode Sediaan: ${item["stockcode"] ?? ""}"),
                                                      Text(
                                                          "Nama Sediaan: ${item["nama"] ?? ""}"),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        item["nokanvas"] == ""
                                                            ? "[Service]"
                                                            : "${item["nokanvas"] ?? ""} • No. ${item["nourutkanvas"] ?? "0"}",
                                                        style: TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child:
                                                                TextFormField(
                                                              controller:
                                                                  qtyController,
                                                              decoration:
                                                                  const InputDecoration(
                                                                      labelText:
                                                                          "Qty"),
                                                              keyboardType:
                                                                  TextInputType
                                                                      .number,
                                                              onChanged: (_) =>
                                                                  setDialogState(
                                                                      () {}),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              width: 12),
                                                          Text(
                                                              "Sisa Qty: ${item["qty_max"]}"),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 8),
                                                      TextFormField(
                                                        readOnly: true,
                                                        controller:
                                                            priceController,
                                                        decoration:
                                                            const InputDecoration(
                                                                labelText:
                                                                    "Harga Sediaan"),
                                                        keyboardType:
                                                            TextInputType
                                                                .number,
                                                        onChanged: (_) =>
                                                            setDialogState(
                                                                () {}),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child:
                                                                TextFormField(
                                                              readOnly: isBonus,
                                                              controller:
                                                                  discountPercentController,
                                                              decoration:
                                                                  const InputDecoration(
                                                                      labelText:
                                                                          "Discount (%)"),
                                                              keyboardType:
                                                                  TextInputType
                                                                      .number,
                                                              onChanged: (_) =>
                                                                  setDialogState(
                                                                      () {}),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              width: 12),
                                                          Expanded(
                                                            child:
                                                                TextFormField(
                                                              readOnly: isBonus,
                                                              controller:
                                                                  discountController,
                                                              decoration:
                                                                  const InputDecoration(
                                                                      labelText:
                                                                          "Discount (Rp)"),
                                                              keyboardType:
                                                                  TextInputType
                                                                      .number,
                                                              onChanged: (_) =>
                                                                  setDialogState(
                                                                      () {}),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Row(
                                                        children: [
                                                          isGaransi
                                                              ? Icon(
                                                                  Icons
                                                                      .check_box,
                                                                  color: Colors
                                                                      .deepPurple)
                                                              : Checkbox(
                                                                  value:
                                                                      isBonus,
                                                                  onChanged: (val) =>
                                                                      setDialogState(() =>
                                                                          isBonus =
                                                                              val ?? false),
                                                                ),
                                                          const Text("Bonus"),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        "S. Total Sediaan : Rp ${isBonus ? "0" : sub.toStringAsFixed(0)}",
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                actions: [
                                                  ElevatedButton.icon(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                            backgroundColor:
                                                                Colors.green),
                                                    onPressed: () {
                                                      if (q > item["qty_max"] &&
                                                          !item["service"]) {
                                                        Fluttertoast.showToast(
                                                            msg:
                                                                "Tidak boleh melebihi Sisa Qty",
                                                            timeInSecForIosWeb:
                                                                5);
                                                      } else {
                                                        Navigator.pop(ctx, {
                                                          "qty": q,
                                                          "harga": h,
                                                          "discnom": dNom,
                                                          "disc1": dPct,
                                                          "bonus":
                                                              isBonus ? 1 : 0,
                                                          "subtotal": sub,
                                                        });
                                                      }
                                                    },
                                                    icon: const Icon(
                                                        Icons.check,
                                                        color: Colors.white),
                                                    label: const Text(
                                                      "SIMPAN",
                                                      style: TextStyle(
                                                          color: Colors.white),
                                                    ),
                                                  ),
                                                  ElevatedButton.icon(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                            backgroundColor:
                                                                Colors.red),
                                                    onPressed: () =>
                                                        Navigator.pop(ctx),
                                                    icon: const Icon(
                                                      Icons.close,
                                                      color: Colors.white,
                                                    ),
                                                    label: const Text(
                                                      "BATAL",
                                                      style: TextStyle(
                                                          color: Colors.white),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            },
                                          );
                                        },
                                      );

                                      if (result != null) {
                                        setState(() {
                                          orderItems[index] = {
                                            ...orderItems[index],
                                            ...result,
                                          };
                                        });
                                      }
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () {
                                      setState(() {
                                        orderItems.removeAt(index);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  )
                else
                  // === TAMPILAN CARD (seperti sebelumnya) ===
                  Column(
                    children: orderItems.asMap().entries.map((entry) {
                      final index = entry.key;
                      final item = entry.value;

                      final int qty = item["qty"] ?? 0;
                      final double harga = (item["harga"] ?? 0).toDouble();
                      final double discNom = (item["discnom"] ?? 0).toDouble();
                      final double discPct = (item["disc1"] ?? 0).toDouble();
                      bool isBonus = (item["bonus"] ?? 0) == 1;
                      final double subtotal = isBonus
                          ? 0
                          : (qty * harga) -
                              discNom -
                              ((qty * harga * discPct) / 100);

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.15),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.blue.shade50,
                              child: Text(
                                "${index + 1}",
                                style: const TextStyle(color: Colors.blue),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "(${item["stockcode"] ?? ""}) ${item["nama"] ?? ""}",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16),
                                  ),
                                  const SizedBox(height: 4),
                                  isBonus
                                      ? Wrap(
                                          spacing: 10,
                                          runSpacing: 2,
                                          children: [
                                              Text(
                                                  "Bonus: $qty ${item["unit"] ?? ""}")
                                            ])
                                      : Wrap(
                                          spacing: 10,
                                          runSpacing: 2,
                                          children: [
                                            Text(
                                                "Qty: $qty ${item["unit"] ?? ""} x Harga: ${formatRupiah(harga)}"),
                                            Text(
                                                "Disc: ${formatRupiah(discNom)} + ${discPct.toStringAsFixed(0)}%"),
                                          ],
                                        ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "Sub Total : ${formatRupiah(subtotal)}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color.fromARGB(255, 165, 16, 48),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit,
                                      color: Colors.grey),
                                  tooltip: "Edit",
                                  onPressed: () async {
                                    final result =
                                        await showDialog<Map<String, dynamic>>(
                                      context: context,
                                      builder: (ctx) {
                                        final qtyController =
                                            TextEditingController(
                                                text: qty.toString());
                                        final priceController =
                                            TextEditingController(
                                                text: harga.toString());
                                        final discountController =
                                            TextEditingController(
                                                text: discNom.toString());
                                        final discountPercentController =
                                            TextEditingController(
                                                text: discPct.toString());

                                        return StatefulBuilder(
                                          builder: (ctx, setDialogState) {
                                            int q = int.tryParse(
                                                    qtyController.text) ??
                                                0;
                                            double h = double.tryParse(
                                                    priceController.text) ??
                                                0;
                                            double dNom = double.tryParse(
                                                    discountController.text) ??
                                                0;
                                            double dPct = double.tryParse(
                                                    discountPercentController
                                                        .text) ??
                                                0;
                                            // print("what? $isBonus");
                                            double sub = isBonus
                                                ? 0
                                                : (q * h) -
                                                    dNom -
                                                    ((q * h * dPct) / 100);

                                            return AlertDialog(
                                              title: const Text("Edit"),
                                              content: SingleChildScrollView(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                        "Kode Sediaan: ${item["stockcode"] ?? ""}"),
                                                    Text(
                                                        "Nama Sediaan: ${item["nama"] ?? ""}"),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      item["nokanvas"] == ""
                                                          ? "[Service]"
                                                          : "${item["nokanvas"] ?? ""} • No. ${item["nourutkanvas"] ?? "0"}",
                                                      style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: TextFormField(
                                                            controller:
                                                                qtyController,
                                                            decoration:
                                                                const InputDecoration(
                                                                    labelText:
                                                                        "Qty"),
                                                            keyboardType:
                                                                TextInputType
                                                                    .number,
                                                            onChanged: (_) =>
                                                                setDialogState(
                                                                    () {}),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 12),
                                                        Text(
                                                            "Sisa Qty: ${item["qty_max"]}"),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    TextFormField(
                                                      readOnly: true,
                                                      controller:
                                                          priceController,
                                                      decoration:
                                                          const InputDecoration(
                                                              labelText:
                                                                  "Harga Sediaan"),
                                                      keyboardType:
                                                          TextInputType.number,
                                                      onChanged: (_) =>
                                                          setDialogState(() {}),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: TextFormField(
                                                            readOnly: isBonus,
                                                            controller:
                                                                discountPercentController,
                                                            decoration:
                                                                const InputDecoration(
                                                                    labelText:
                                                                        "Discount (%)"),
                                                            keyboardType:
                                                                TextInputType
                                                                    .number,
                                                            onChanged: (_) =>
                                                                setDialogState(
                                                                    () {}),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 12),
                                                        Expanded(
                                                          child: TextFormField(
                                                            readOnly: isBonus,
                                                            controller:
                                                                discountController,
                                                            decoration:
                                                                const InputDecoration(
                                                                    labelText:
                                                                        "Discount (Rp)"),
                                                            keyboardType:
                                                                TextInputType
                                                                    .number,
                                                            onChanged: (_) =>
                                                                setDialogState(
                                                                    () {}),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Row(
                                                      children: [
                                                        isGaransi
                                                            ? Icon(
                                                                Icons.check_box,
                                                                color: Colors
                                                                    .deepPurple)
                                                            : Checkbox(
                                                                value: isBonus,
                                                                onChanged: (val) =>
                                                                    setDialogState(() =>
                                                                        isBonus =
                                                                            val ??
                                                                                false),
                                                              ),
                                                        const Text("Bonus"),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      "S. Total Sediaan : Rp ${isBonus ? "0" : formatRupiah(sub)}",
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              actions: [
                                                ElevatedButton.icon(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.green),
                                                  onPressed: () {
                                                    if (q > item["qty_max"] &&
                                                        !item["service"]) {
                                                      Fluttertoast.showToast(
                                                          msg:
                                                              "Tidak boleh melebihi Sisa Qty",
                                                          timeInSecForIosWeb:
                                                              5);
                                                    } else {
                                                      Navigator.pop(ctx, {
                                                        "qty": q,
                                                        "harga": h,
                                                        "discnom": dNom,
                                                        "disc1": dPct,
                                                        "bonus":
                                                            isBonus ? 1 : 0,
                                                        "subtotal": sub,
                                                      });
                                                    }
                                                  },
                                                  icon: const Icon(Icons.check,
                                                      color: Colors.white),
                                                  label: const Text(
                                                    "SIMPAN",
                                                    style: TextStyle(
                                                        color: Colors.white),
                                                  ),
                                                ),
                                                ElevatedButton.icon(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                          backgroundColor:
                                                              Colors.red),
                                                  onPressed: () =>
                                                      Navigator.pop(ctx),
                                                  icon: const Icon(
                                                    Icons.close,
                                                    color: Colors.white,
                                                  ),
                                                  label: const Text(
                                                    "BATAL",
                                                    style: TextStyle(
                                                        color: Colors.white),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        );
                                      },
                                    );

                                    if (result != null) {
                                      setState(() {
                                        orderItems[index] = {
                                          ...orderItems[index],
                                          ...result,
                                        };
                                      });
                                    }
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  tooltip: "Hapus Item",
                                  onPressed: () {
                                    setState(() {
                                      orderItems.removeAt(index);
                                    });
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                const SizedBox(height: 12),
                // --- GRAND TOTAL ---
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Grand Total",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        formatRupiah(orderItems.fold<double>(0, (sum, item) {
                          final qty = (item["qty"] ?? 0).toDouble();
                          final harga = (item["harga"] ?? 0).toDouble();
                          final discNom = (item["discnom"] ?? 0).toDouble();
                          final discPct = (item["disc1"] ?? 0).toDouble();
                          bool isBonus = (item["bonus"] ?? 0) == 1;
                          final subtotal = isBonus
                              ? 0
                              : (qty * harga) -
                                  discNom -
                                  ((qty * harga * discPct) / 100);
                          return sum + subtotal;
                        })),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Color.fromARGB(255, 165, 16, 48)),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: 12),
              _loading
            ? const Center(child: CircularProgressIndicator())
            : ElevatedButton.icon(
                  style: ButtonStyle(
                      backgroundColor: WidgetStatePropertyAll(Colors.red[500])),
                  onPressed: _submitOrder,
                  icon: const Icon(
                    Icons.send,
                    color: Colors.white,
                  ),
                  label: const Text(
                    "Submit Order",
                    style: TextStyle(color: Colors.white),
                  ),
                )
              ],
            ),
          ),
      ),
    ]));
  }

  Widget _buildInputField(
      {required String label,
      String? initialValue,
      required Function(String) onChanged,
      double? width,
      int maxLines = 1,
      bool isNumber = false}) {
    final field = TextFormField(
      initialValue: initialValue,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onChanged: onChanged,
      keyboardType: isNumber ? TextInputType.number : null,
    );

    if (width != null) {
      return SizedBox(width: width, child: field);
    }
    return field;
  }

  Widget _buildDetailTile(
      IconData icon, String label, String value, bool isWide) {
    return SizedBox(
      width: isWide ? 220 : double.infinity,
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blueGrey),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                        fontWeight: FontWeight.w500)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showProgressDialog(
    BuildContext context, String message, int step, int totalSteps) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text("Progress: $step / $totalSteps"),
        ],
      ),
    ),
  );
}
