import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:service/data_model/OrderHistory.dart';
import 'package:service/screens/view/report/order_detail_page.dart';
import 'package:service/services/database_helper.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  late Future<List<OrderHistory>> _futureOrders;

  DateTime? _dariTanggal;
  DateTime? _sampaiTanggal;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _dariTanggal = today;
    _sampaiTanggal = today;
    _loadData(); // default load tanpa filter
  }

  void _loadData() {
    final dbhelper = DatabaseHelper();
    _futureOrders = dbhelper.fetchOrderHistory(
      dari: _dariTanggal,
      sampai: _sampaiTanggal,
    );
    setState(() {});
  }

  Future<void> _pilihTanggal(BuildContext context, bool isDari) async {
    // gunakan context baru dari showDialog agar punya MaterialLocalizations
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (context) => Theme(
        data: Theme.of(context),
        child: DatePickerDialog(
          initialDate: isDari
              ? (_dariTanggal ?? DateTime.now())
              : (_sampaiTanggal ?? DateTime.now()),
          firstDate: DateTime(2023),
          lastDate: DateTime(2100),
          // hilangkan locale kalau bikin error
        ),
      ),
    );

    if (picked != null) {
      setState(() {
        if (isDari) {
          _dariTanggal = picked;
        } else {
          _sampaiTanggal = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('yyyy-MM-dd');
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "History",
          style: TextStyle(fontWeight: FontWeight.w500, color: Colors.blueGrey),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: Stack(
        children: [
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
                          width:
                              constraints.maxWidth * 0.4, // kecilin proporsinya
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

          Column(
            children: [
              // Filter tanggal
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _pilihTanggal(context, true),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: "Dari Tanggal",
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                          ),
                          child: Text(
                            _dariTanggal != null
                                ? dateFormat.format(_dariTanggal!)
                                : "-",
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () => _pilihTanggal(context, false),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: "Sampai Tanggal",
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                          ),
                          child: Text(
                            _sampaiTanggal != null
                                ? dateFormat.format(_sampaiTanggal!)
                                : "-",
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.search, color: Colors.white),
                      label: const Text("Tampilkan",
                          style: TextStyle(color: Colors.white)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 199, 35, 49),
                      ),
                      onPressed: _loadData,
                    ),
                  ],
                ),
              ),

              // Data list
              Expanded(
                child: FutureBuilder<List<OrderHistory>>(
                  future: _futureOrders,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (snapshot.hasError) {
                      return Center(child: Text('${snapshot.error}'));
                    } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(child: Text('Tidak ada riwayat.'));
                    } else {
                      final orders = snapshot.data!;
                      final isLandscape = MediaQuery.of(context).orientation ==
                          Orientation.landscape;

                      return isLandscape
                          ? GridView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: orders.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 1.8,
                              ),
                              itemBuilder: (context, index) {
                                return _buildOrderCard(context, orders[index]);
                              },
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: orders.length,
                              itemBuilder: (context, index) {
                                return _buildOrderCard(context, orders[index]);
                              },
                            );
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String formatRupiah(num number) {
    return 'Rp.${NumberFormat('#,##0', 'id_ID').format(number)}';
  }

  Widget _buildOrderCard(BuildContext context, OrderHistory order) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OrderDetailPage(order: order),
          ),
        );
      },
      child: Card(
        color: Colors.white.withOpacity(0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      order.nobukti,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: order.status
                          ? Colors.green.withOpacity(0.15)
                          : Colors.orange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      order.status ? "Selesai" : "Pending",
                      style: TextStyle(
                        fontSize: 12,
                        color: order.status ? Colors.green : Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _buildInfoRow(
                Icons.date_range,
                DateFormat("dd MMM yyyy HH:mm", "id_ID").format(
                  DateTime.tryParse(order.tanggal.toString()) ?? DateTime.now(),
                ),
              ),
              _buildInfoRow(Icons.person, "Customer: ${order.customer}"),
              _buildInfoRow(Icons.badge, "Salesman: ${order.salesman}"),
              _buildInfoRow(Icons.monetization_on,
                  "Total: Rp ${formatRupiah(order.total)}",
                  bold: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: Colors.black87,
                fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
