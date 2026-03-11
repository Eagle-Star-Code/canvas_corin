import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:canvas/app_config.dart';
import 'package:canvas/data_model/OrderHistory.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:canvas/services/database_helper.dart';
import 'package:image/image.dart' as img;

class OrderDetailPage extends StatefulWidget {
  final OrderHistory order;

  const OrderDetailPage({super.key, required this.order});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  Map<String, dynamic>? _orderDetail;
  bool _printing = false;

  bool _loading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _checkPermissions().then((_) {
      _initBluetooth();
      initializeDateFormatting('id_ID', null);
      _fetchOrderDetail();
    });
  }

  Future<void> _checkPermissions() async {
    // Android 12+ butuh izin runtime
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();
  }

  void _showPrintingDialog() {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text("Sedang mencetak...", style: TextStyle(fontSize: 16))
          ],
        ),
      ),
    ),
  );
}

void _hidePrintingDialog() {
  if (Navigator.canPop(context)) {
    Navigator.pop(context);
  }
}


  Future<void> _initBluetooth() async {
    List<BluetoothDevice> devices = [];
    try {
      devices = await bluetooth.getBondedDevices();
      debugPrint("=== Devices Found ===");
      for (var d in devices) {
        debugPrint("Device: ${d.name} - ${d.address}");
      }
      debugPrint("====================");
    } catch (e) {
      debugPrint("Error getBondedDevices: $e");
    }

    if (!mounted) return;
    setState(() {
      _devices = devices;
      if (_devices.isNotEmpty) _selectedDevice = _devices.first;
    });
  }

  Future<void> _fetchOrderDetail() async {
    setState(() => _loading = true);

    final result = await DatabaseHelper().getOrderDetail(widget.order.nobukti);

    if (!mounted) return;

    if (result['success']) {
      setState(() {
        _orderDetail = result['data'];
        _loading = false;
      });
    } else {
      setState(() {
        _error = result['message'];
        _loading = false;
      });
    }
  }

  Future<String> _loadImageToFile() async {
  final bytes = await rootBundle.load('assets/images/maxxipanjanglogo.png');
  final raw = img.decodeImage(bytes.buffer.asUint8List());

  if (raw == null) throw Exception("Gagal decode logo");

  // IWARE sangat stabil jika width <= 320px
  final resized = img.copyResize(raw, width: 320);

  // Grayscale
  final gray = img.grayscale(resized);

  // Black & white (threshold)
  const threshold = 128;
  for (int y = 0; y < gray.height; y++) {
    for (int x = 0; x < gray.width; x++) {
      int p = gray.getPixel(x, y);
      int l = img.getLuminance(p);
      gray.setPixelRgba(
        x, y,
        l < threshold ? 0 : 255,
        l < threshold ? 0 : 255,
        l < threshold ? 0 : 255
      );
    }
  }

  // Encode ke BMP (PALING AMAN UNTUK IWARE)
  final dir = await getTemporaryDirectory();
  final file = File("${dir.path}/iware_logo.bmp");
  await file.writeAsBytes(img.encodeBmp(gray));

  return file.path;
}

  Future<void> _safeDisconnect() async {
    try {
      bool? connected = await bluetooth.isConnected;
      if (connected == true) {
        await bluetooth.disconnect();
        await Future.delayed(const Duration(milliseconds: 500));
      }
    } catch (_) {}
  }


  Future<void> _printOrder() async {
  
  // ===== PRINT LOCK =====
  if (_printing) return;
  _printing = true;

  final order = _orderDetail!;
  _showPrintingDialog();



  try {
    if (_selectedDevice == null) {
      _showMessage("Tidak ada printer yang dipilih");
      return;
    }

    await _safeDisconnect();

    _showMessage("Menyambungkan ke printer...");
    try {
      await bluetooth.connect(_selectedDevice!);
      await Future.delayed(const Duration(milliseconds: 800));
    } catch (e) {
      _showMessage("Gagal konek ke printer");
      return;
    }

    final logoPath = await _loadImageToFile();
    final logoFile = File(logoPath);
    final logoSize = await logoFile.length();

    if (logoSize > 150000) {
      _showMessage(
        "Ukuran logo terlalu besar (${(logoSize / 1024).toStringAsFixed(1)} KB)\n"
        "Logo besar dapat menyebabkan hasil print rusak.\n"
        "Perkecil gambar ke ≤ 150 KB."
      );
      return;
    }

    // ================= PRINTING =================

    await bluetooth.printImage(logoPath);
    await Future.delayed(const Duration(milliseconds: 2500));

    if (_selectedDevice!.name?.toUpperCase().contains("RPP02N") ?? false) {
      await bluetooth.writeBytes(Uint8List.fromList([0x1B, 0x4D, 0x01]));
      await bluetooth.writeBytes(Uint8List.fromList([0x1B, 0x21, 0x01]));
      await bluetooth.writeBytes(Uint8List.fromList([0x1D, 0x21, 0x01]));
    }

    if (await bluetooth.isConnected != true) {
      _showMessage("Printer terputus saat mencetak.\nPrint dibatalkan.");
      return;
    }

    final formatter = NumberFormat("#,###", "id_ID");
    final now = DateFormat("yyyy-MM-dd HH:mm:ss").format(DateTime.now());

    // bluetooth.printCustom("PT. Corin Mulia Gemilang - Maxxi", 0, 1);
    // bluetooth.printCustom("Sales : ${order['salesman']}", 0, 1);
    // bluetooth.printCustom(order['tanggal'], 0, 1);
    // bluetooth.printNewLine();

    bluetooth.printCustom("PT. Corin Mulia Gemilang - Maxxi", 0, 1);
    await Future.delayed(const Duration(milliseconds: 80));

    bluetooth.printCustom("Sales : ${order['salesman']}", 0, 1);
    await Future.delayed(const Duration(milliseconds: 80));

    bluetooth.printCustom(order['tanggal'], 0, 1);
    await Future.delayed(const Duration(milliseconds: 80));

    bluetooth.printNewLine();
    await Future.delayed(const Duration(milliseconds: 100));


    bluetooth.printCustom("Pelanggan : ${order['customer']}", 0, 0);
    // bluetooth.printCustom("Penerima : ${order['penerima']}", 0, 0);
    // bluetooth.printCustom("No. Kontrak : ${order['kontrak']}", 0, 0);
    // bluetooth.printCustom("No. Mesin : ${order['nomesin']}", 0, 0);
    // bluetooth.printCustom("No. Seri : ${order['noseri']}", 0, 0);
    // bluetooth.printCustom("KM Mesin : ${order['kmmesin']}", 0, 0);
    // bluetooth.printCustom("Jam Kerja Mesin : ${order['jamkerjamesin']}", 0, 0);
    // bluetooth.printCustom("No Garansi : ${order['nogaransi']}", 0, 0);
    bluetooth.printNewLine();

    // bluetooth.printCustom("------------------------------------------", 0, 1);

    bluetooth.printCustom("------------------------------------------", 0, 1);
    await Future.delayed(const Duration(milliseconds: 80));


    // for (var item in order['detail']) {
    //   bluetooth.printCustom("${item['stockname']}", 0, 0);
    //   bluetooth.printCustom(
    //     "${item['qty']} ${item['unit']} x Rp ${formatter.format(item['harga'])}   Rp ${formatter.format(item['total'])}",
    //     0, 0,
    //   );
    //   bluetooth.printCustom("Disc: -Rp ${formatter.format(item['disctotal'])}", 0, 0);
    //   bluetooth.printNewLine();
    // }

    int counter = 0;

    for (var item in order['detail']) {
      counter++;

      // Safety check setiap item
      if (await bluetooth.isConnected != true) {
        throw Exception("Printer terputus di tengah cetak");
      }

      // Nama barang
      bluetooth.printCustom(item['stockname'], 0, 0);
      await Future.delayed(const Duration(milliseconds: 120));

      // Qty x Harga
      bluetooth.printCustom(
        "${item['qty']} ${item['unit']} x Rp ${formatter.format(item['harga'])} Rp ${formatter.format(item['total'])}",
        0,
        0,
      );
      await Future.delayed(const Duration(milliseconds: 150));

      // Diskon
      bluetooth.printCustom(
        "Disc: -Rp ${formatter.format(item['disctotal'])}",
        0,
        0,
      );
      await Future.delayed(const Duration(milliseconds: 150));
      bluetooth.printNewLine();
      await Future.delayed(const Duration(milliseconds: 120));

      // ===== THROTTLE SETIAP 5 ITEM =====
      if (counter % 5 == 0) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }

    // bluetooth.printCustom("------------------------------------------", 0, 1);

    bluetooth.printCustom("------------------------------------------", 0, 1);
    await Future.delayed(const Duration(milliseconds: 80));

    bluetooth.printCustom("Total : Rp ${formatter.format(order['total'])}", 0, 2);
    bluetooth.printNewLine();

    bluetooth.printCustom("CASH : Rp ${formatter.format(order['total'])}", 0, 2);
    bluetooth.printCustom("KEMBALIAN : Rp 0", 0, 2);
    bluetooth.printNewLine();

    // bluetooth.printCustom("User Cetak : ${order['salesman']}", 0, 0);
    // bluetooth.printCustom("Apk Ver : S.6.0.6-p", 0, 0);
    // bluetooth.printCustom(now, 0, 0);
    // bluetooth.printNewLine();

    bluetooth.printCustom("User Cetak : ${order['salesman']}", 0, 0);
    await Future.delayed(const Duration(milliseconds: 100));

    bluetooth.printCustom("Apk Ver : S.6.0.7-p", 0, 0);
    await Future.delayed(const Duration(milliseconds: 100));

    bluetooth.printCustom(now, 0, 0);
    await Future.delayed(const Duration(milliseconds: 120));

    bluetooth.printNewLine();


    bluetooth.printCustom("** TERIMA KASIH **", 0, 1);
  }

  catch (e) {
    _showMessage("Error saat print: $e");
  }

  // finally {
  //   _hidePrintingDialog(); 
  //   await _safeDisconnect();
  //   _showMessage("Print selesai");
  // }

  finally {
    await Future.delayed(const Duration(seconds: 2));
    await _safeDisconnect();
    _hidePrintingDialog();
    _showMessage("Print selesai");
    _printing = false;
  }

}

void _showMessage(String msg) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(msg),
      duration: const Duration(seconds: 3),
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat("#,###", "id_ID");

    final totaldev = (_orderDetail?['total'] ?? 0).toDouble();
    final ongkos = (_orderDetail?['ongkos'] ?? 0).toDouble();

    final total = totaldev + ongkos;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Detail Pesanan"),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.blueGrey),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _orderDetail == null
                  ? const Center(child: Text("Data tidak ditemukan"))
                  : Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 3,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // --- HEADER ---
                                    Center(
                                      child: Column(
                                        children: [
                                          SizedBox(
                                            height:
                                                40, // kira-kira setara fontSize 18–20
                                            child: Image.asset(
                                              "assets/images/logoprintbw.png",
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                          const Text(
                                            "PT. Corin Mulia Gemilang - Maxxi",
                                            style: TextStyle(
                                              fontSize: 14,
                                            ),
                                          ),
                                          Text(
                                              "Sales : ${_orderDetail!['salesman']}"),
                                          Text(
                                            DateFormat("yyyy-MM-dd HH:mm:ss")
                                                .format(DateTime.tryParse(
                                                        _orderDetail!['tanggal']
                                                            .toString()) ??
                                                    DateTime.now()),
                                          ),
                                          const SizedBox(height: 14),
                                          Align(
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                  "Pelanggan : ${_orderDetail!['customer']}")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: Text(
                                          //         "Penerima : ${_orderDetail!['penerima']}")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: Text(
                                          //         "No. Kontrak : ${_orderDetail!['kontrak']}")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: const Text("Tujuan : ")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: Text(
                                          //         "No. Mesin : ${_orderDetail!['nomesin']}")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: Text(
                                          //         "No. Seri : ${_orderDetail!['noseri']}")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: Text(
                                          //         "KM Mesin :${_orderDetail!['kmmesin']}")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: Text(
                                          //         "Jam Kerja Mesin : ${_orderDetail!['jamkerjamesin']}")),
                                          // Align(
                                          //     alignment: Alignment.centerLeft,
                                          //     child: Text(
                                          //         "No Garansi : ${_orderDetail!['nogaransi']}")),
                                        ],
                                      ),
                                    ),
                                    const Divider(),

                                    // --- DETAIL ITEM ---
                                    ...List.generate(
                                      _orderDetail!['detail'].length,
                                      (i) {
                                        final item = _orderDetail!['detail'][i];
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 8),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item['stockname'],
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w600),
                                              ),
                                              Text(
                                                  "${item['qty']} ${item['unit']} x Rp ${formatter.format(item['harga'])} Rp ${formatter.format(item['total'])}"),
                                              Text(
                                                "Disc: -Rp ${formatter.format(item['disctotal'])}",
                                              )
                                            ],
                                          ),
                                        );
                                      },
                                    ),

                                    const Divider(),
                                    // Align(
                                    //     alignment: Alignment.centerRight,
                                    //     child: Text(
                                    //         "Ongkir : Rp ${formatter.format(_orderDetail!['ongkos'])}")),
                                    // Align(
                                    //     alignment: Alignment.centerRight,
                                    //     child: Text(
                                    //         "Subtotal : Rp ${formatter.format(_orderDetail!['subtotal'])}")),
                                    // Align(
                                    //     alignment: Alignment.centerRight,
                                    //     child: Text(
                                            // "Total Disc : -Rp ${formatter.format(_orderDetail!['disctotal'])}")),
                                    Align(
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          "Total : Rp ${formatter.format(total)}",
                                        )),
                                    const SizedBox(height: 12),
                                    Align(
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                            "CASH : Rp ${formatter.format(total)}")),
                                    const Align(
                                        alignment: Alignment.centerRight,
                                        child: Text("KEMBALIAN : Rp 0")),
                                    const Divider(),
                                    Text(
                                        "User Cetak : ${_orderDetail!['salesman']}"),
                                    const Text("Apk Ver : S.6.0.7-p"),
                                    const SizedBox(height: 18),
                                    Align(
                                      alignment: Alignment.center,
                                      child: Text(
                                          DateFormat("yyyy-MM-dd HH:mm:ss")
                                              .format(DateTime.now())),
                                    ),
                                    const SizedBox(height: 24),
                                    const Center(
                                        child: Text("** TERIMA KASIH **",
                                            style: TextStyle(
                                                fontWeight: FontWeight.bold))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 16,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Pilih Printer",
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButton<BluetoothDevice>(
                                      isExpanded: true,
                                      value: _selectedDevice,
                                      hint:
                                          const Text("Pilih printer Bluetooth"),
                                      items: _devices.map((device) {
                                        return DropdownMenuItem(
                                          value: device,
                                          child: Text(
                                              "${device.name} (${device.address})"),
                                        );
                                      }).toList(),
                                      onChanged: (BluetoothDevice? device) {
                                        setState(() {
                                          _selectedDevice = device;
                                        });
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.refresh),
                                    onPressed: _initBluetooth,
                                    tooltip: "Refresh daftar printer",
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // --- PRINT BUTTON ---
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _printOrder,
                                icon: const Icon(Icons.print,
                                    color: Colors.white),
                                label: const Text("Print Nota",
                                    style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      const Color.fromARGB(255, 199, 35, 49),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      ],
                    ),
    );
  }
}
