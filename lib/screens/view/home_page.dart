import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:service/data_model/city.dart';
import 'package:service/data_model/customer.dart';
import 'package:service/data_model/customer_model.dart';
import 'package:service/data_model/province.dart';
import 'package:service/repositories/auth_repository.dart';
import 'package:service/screens/auth/login.dart';
import 'package:service/screens/view/customer/add_customer.dart';
import 'package:service/screens/view/order/order_page.dart';
import 'package:service/screens/view/report/order_history_report.dart';
import 'package:service/services/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'report/stock_report_page.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

class HomePage extends StatefulWidget {
  final String name;
  const HomePage({super.key, required this.name});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;
  bool _isCollapsed = false;

  final TextEditingController _searchController = TextEditingController();
  List<Province> _provinces = [];
  List<City> _allCities = [];
  List<City> _filteredCities = [];
  List<CustomerModel> _customers = [];
  Province? _selectedProvince;
  City? _selectedCity;
  Customer? _selectedCustomer;

  @override
  void initState() {
    super.initState();
    _loadDropdownData();
  }

  Future<void> _loadDropdownData() async {
    final dbHelper = DatabaseHelper();
    final provinces = await dbHelper.getProvinces();
    final cities = await dbHelper.getCities();
    final customers = await dbHelper.getCustomers();

    setState(() {
      _provinces = provinces;
      _allCities = cities;
      _customers = customers;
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

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Konfirmasi Logout"),
        content: const Text("Apakah Anda yakin ingin logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text("Logout",
                style: TextStyle(
                  color: Color(0xffFB0202),
                )),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final dbAuth = AuthRepository();
      await dbAuth.getLogoutResponse();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => Login()),
          (route) => false,
        );
      }
    }
  }

  Future<bool> _onWillPop() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return false;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Konfirmasi Logout"),
        content: const Text("Apakah Anda yakin ingin logout?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Batal")),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Logout",
                  style: TextStyle(
                    color: Color(0xffFB0202),
                  ))),
        ],
      ),
    );

    if (confirm == true) {
      final dbAuth = AuthRepository();
      final logoutResponse = await dbAuth.getLogoutResponse();
      if (logoutResponse != null) {
        print("Logout success from API");
      } else {
        print("Logout from API failed or skipped");
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      final dbHelper = DatabaseHelper();
      await dbHelper.clearStocksTable();

      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => Login()),
          (route) => false,
        );
      }
    }
    return false;
  }

  Widget _buildPageContent(int index) {
    switch (index) {
      case 0:
        return const OrderFormPage();
      case 1:
        return const AddCustomerPage();
      case 2:
        return const StockReportPage();
      case 3:
        return const OrderHistoryPage();
      case 4:
        return const SizedBox();
      default:
        return const Center(child: Text('Tidak ditemukan'));
    }
  }

  @override
  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isLandscape = mediaQuery.orientation == Orientation.landscape;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: isLandscape
            ? Row(
                children: [
                  // sidebar
                  _buildSidebar(),
                  const VerticalDivider(thickness: 1, width: 1),
                  // konten + wifi
                  Expanded(
                    child: Stack(
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: _buildPageContent(_currentIndex),
                        ),
                        Positioned(
                          top: 16,
                          right: 16,
                          child: const WifiIndicator(),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Stack(
                children: [
                  _buildPageContent(_currentIndex),
                  Positioned(
                    top: 16,
                    right: 16,
                    child: const WifiIndicator(),
                  ),
                ],
              ),
        bottomNavigationBar: isLandscape ? null : _buildBottomNav(),
      ),
    );
  }

  /// sidebar khusus landscape
  Widget _buildSidebar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: _isCollapsed ? 70 : 240,
      color: Colors.white,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() => _isCollapsed = !_isCollapsed);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  alignment: Alignment.center,
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 120,
                    height: 120,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              _buildMenuItem(Icons.shopping_bag_outlined, "Baru", 0),
              _buildMenuItem(Icons.people, "Customer Baru", 1),
              if (!_isCollapsed)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    "Laporan",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              _buildMenuItem(Icons.analytics, "Qty", 2),
              _buildMenuItem(Icons.history, "History", 3),
              const SizedBox(height: 16),
              const Divider(),
              _buildMenuItem(Icons.logout, "Logout", 4),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  /// bottom nav khusus portrait
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Colors.grey, width: 0.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
          )
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 4) {
            _logout();
          } else {
            setState(() => _currentIndex = index);
          }
        },
        selectedItemColor: const Color(0xffFB0202),
        unselectedItemColor: Colors.grey.shade600,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag_outlined),
            label: 'Baru',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Customer',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'Qty',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.logout),
            label: 'Logout',
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    return InkWell(
      onTap: () {
        if (index == 4) {
          _logout();
        } else {
          setState(() => _currentIndex = index);
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xffFB0202) : Colors.grey.shade300,
            width: 1.5,
          ),
        ),
        child: ClipRect(
          child: Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              Icon(
                icon,
                size: 20,
                color:
                    isSelected ? const Color(0xffFB0202) : Colors.grey.shade600,
              ),
              if (!_isCollapsed) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? const Color(0xffFB0202)
                          : Colors.grey.shade800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class WifiIndicator extends StatefulWidget {
  const WifiIndicator({super.key});

  @override
  State<WifiIndicator> createState() => _WifiIndicatorState();
}

class _WifiIndicatorState extends State<WifiIndicator> {
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();

    InternetConnection().hasInternetAccess.then((status) {
      setState(() => _isConnected = status);
    });

    InternetConnection().onStatusChange.listen((status) {
      setState(() {
        _isConnected = status == InternetStatus.connected;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.wifi,
            color: _isConnected ? Colors.green : Colors.red,
            size: 18,
          ),
          const SizedBox(height: 4),
          Text(
            _isConnected ? "Connected" : "Not Connected",
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: _isConnected ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}
