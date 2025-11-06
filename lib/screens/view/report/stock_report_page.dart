import 'package:flutter/material.dart';
import 'package:service/data_model/stock.dart';
import 'package:service/services/database_helper.dart';

class StockReportPage extends StatefulWidget {
  const StockReportPage({super.key});

  @override
  State<StockReportPage> createState() => _StockReportPageState();
}

class _StockReportPageState extends State<StockReportPage> {
  List<Stock> _stocks = [];
  List<Stock> _filteredStocks = [];
  bool _loading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadStocks();
  }

  Future<void> _loadStocks() async {
    final db = await DatabaseHelper().database;
    final List<Map<String, dynamic>> maps = await db.query('stocks');
    final data = maps.map((e) => Stock.fromMap(e)).toList();
    setState(() {
      _stocks = data;
      _filteredStocks = data;
      _loading = false;
    });
  }

  void _filterStocks(String query) {
    query = query.toLowerCase();
    setState(() {
      _searchQuery = query;
      _filteredStocks = _stocks.where((stock) {
        final kode = stock.kode.toLowerCase();
        final nama = stock.nama.toLowerCase();
        final qty = stock.qty?.toString() ?? '';
        return kode.contains(query) ||
            nama.contains(query) ||
            qty.contains(query);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.grey.shade50,
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _stocks.isEmpty
                ? const Center(child: Text("Data stok kosong."))
                : SafeArea(
                    child: Stack(children: [
                      // Gambar marker di belakang
                      Positioned.fill(
                        child: Center(
                          child: Opacity(
                            opacity: 0.2,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return SizedBox(
                                  width: constraints.maxWidth *
                                      0.4, // 40% dari lebar layar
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
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            const SizedBox(height: 10),
                            Text(
                              'LAPORAN QTY',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 36),

                            // Search Bar
                            TextField(
                              onChanged: _filterStocks,
                              decoration: InputDecoration(
                                hintText:
                                    'Cari berdasarkan kode, nama, atau qty...',
                                prefixIcon: const Icon(Icons.search),
                                filled: true,
                                fillColor: Colors.white,
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide:
                                      BorderSide(color: Color(0xffAE0001)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                      color: Color(0xffAE0001), width: 2),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Header
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12, horizontal: 16),
                              decoration: BoxDecoration(
                                color: Color(0xffAE0001),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: const [
                                  Expanded(
                                      flex: 2,
                                      child: Text("Kode",
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold))),
                                  Expanded(
                                      flex: 4,
                                      child: Text("Nama",
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold))),
                                  Expanded(
                                      flex: 2,
                                      child: Text("Qty",
                                          textAlign: TextAlign.end,
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold))),
                                ],
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Data List
                            Expanded(
                              child: _filteredStocks.isEmpty
                                  ? const Center(
                                      child: Text("Data tidak ditemukan."))
                                  : ListView.builder(
                                      itemCount: _filteredStocks.length,
                                      itemBuilder: (context, index) {
                                        final stock = _filteredStocks[index];
                                        return Container(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 12, horizontal: 16),
                                          margin:
                                              const EdgeInsets.only(bottom: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black12,
                                                blurRadius: 4,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: 2,
                                                child: Text(stock.kode),
                                              ),
                                              Expanded(
                                                flex: 4,
                                                child: Text(stock.nama),
                                              ),
                                              Expanded(
                                                flex: 2,
                                                child: Text(
                                                  stock.qty?.toString() ?? '0',
                                                  textAlign: TextAlign.end,
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ]),
                  ));
  }
}
