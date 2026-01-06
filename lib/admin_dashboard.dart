import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'login_page.dart';

// Professional color palette
class AdminAppColors {
  static const Color primaryColor = Color(0xFF1A5D1A);
  static const Color secondaryColor = Color(0xFF2E8B2E);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF212529);
  static const Color textSecondary = Color(0xFF6C757D);
  static const Color borderColor = Color(0xFFE9ECEF);
  static const Color successColor = Color(0xFF28A745);
  static const Color warningColor = Color(0xFFFFC107);
  static const Color infoColor = Color(0xFF17A2B8);
  static const Color dangerColor = Color(0xFFDC3545);
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  int _selectedTab = 0;
  double _sidebarWidth = 280;
  bool _sidebarExpanded = true;
  bool _isLoading = false;
  String _selectedTimeRange = 'This Month';

  // Analytics data
  double _totalRevenue = 0.0;
  int _totalUsers = 0;
  int _totalBusinesses = 0;
  int _totalProducts = 0;
  int _totalOrders = 0;
  double _avgOrderValue = 0.0;
  double _conversionRate = 3.8;

  final List<SalesData> _monthlySales = [];
  final List<CategoryData> _categoryPerformance = [];
  final List<UserGrowthData> _userGrowth = [];
  final List<BusinessData> _topBusinesses = [];
  final List<ProductData> _topProducts = [];

  // Navigation items
  final List<Map<String, dynamic>> _navigationItems = [
    {
      'icon': Icons.dashboard,
      'label': 'Dashboard',
      'pageIndex': 0,
    },
    {
      'icon': Icons.bar_chart,
      'label': 'Analytics',
      'pageIndex': 1,
    },
    {
      'icon': Icons.store,
      'label': 'Businesses',
      'pageIndex': 2,
    },
    {
      'icon': Icons.shopping_bag,
      'label': 'Products',
      'pageIndex': 3,
    },
    {
      'icon': Icons.people,
      'label': 'Users',
      'pageIndex': 4,
    },
    {
      'icon': Icons.receipt_long,
      'label': 'Orders',
      'pageIndex': 5,
    },
    {
      'icon': Icons.payments,
      'label': 'Transactions',
      'pageIndex': 6,
    },
    {
      'icon': Icons.report,
      'label': 'Reports',
      'pageIndex': 7,
    },
    {
      'icon': Icons.settings,
      'label': 'Settings',
      'pageIndex': 8,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load users count
      final usersSnapshot = await _firestore.collection('users').get();
      _totalUsers = usersSnapshot.docs.length;

      // Load businesses count
      final businessesSnapshot = await _firestore.collection('businesses').get();
      _totalBusinesses = businessesSnapshot.docs.length;

      // Load products count
      final productsSnapshot = await _firestore.collection('all_products_master').get();
      _totalProducts = productsSnapshot.docs.length;

      // Load orders and calculate revenue
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      final ordersQuery = await _firestore
          .collection('orders')
          .where('orderDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('orderDate', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .where('status', whereIn: ['delivered', 'completed', 'paid'])
          .get();

      _totalOrders = ordersQuery.docs.length;
      _totalRevenue = ordersQuery.docs.fold(0.0, (sum, doc) {
        final data = doc.data();
        return sum + (data['total'] ?? 0).toDouble();
      });

      // Calculate average order value
      _avgOrderValue = _totalOrders > 0 ? _totalRevenue / _totalOrders : 0;

      // Load monthly sales data
      final salesByDay = <String, double>{};
      for (var doc in ordersQuery.docs) {
        final data = doc.data();
        final date = (data['orderDate'] as Timestamp).toDate();
        final day = DateFormat('MMM dd').format(date);
        final amount = (data['total'] ?? 0).toDouble();
        
        salesByDay[day] = (salesByDay[day] ?? 0) + amount;
      }

      // Sort by date and create chart data
      final sortedDays = salesByDay.keys.toList()
        ..sort((a, b) => DateFormat('MMM dd').parse(a).compareTo(DateFormat('MMM dd').parse(b)));
      
      _monthlySales.clear();
      for (var day in sortedDays.take(15)) { // Show last 15 days
        _monthlySales.add(SalesData(day, salesByDay[day]!));
      }

      // Load category performance
      final categoryStats = <String, double>{};
      for (var doc in productsSnapshot.docs) {
        final data = doc.data();
        final category = data['category'] ?? 'Uncategorized';
        categoryStats[category] = (categoryStats[category] ?? 0) + 1;
      }

      _categoryPerformance.clear();
      final totalProducts = productsSnapshot.docs.length;
      categoryStats.forEach((category, count) {
        final percentage = (count / totalProducts * 100);
        final color = _getCategoryColor(category);
        _categoryPerformance.add(CategoryData(category, percentage, color));
      });

      // Load user growth data (quarterly)
      final _ = await _calculateUserGrowth();

      // Load top businesses
      final topBusinessesQuery = await _firestore
          .collection('businesses')
          .orderBy('ordersCount', descending: true)
          .limit(5)
          .get();

      _topBusinesses.clear();
      for (var doc in topBusinessesQuery.docs) {
        final data = doc.data();
        _topBusinesses.add(BusinessData(
          name: data['businessName'] ?? 'Unknown',
          revenue: (data['totalRevenue'] ?? 0).toDouble(),
          orders: data['ordersCount'] ?? 0,
          rating: (data['businessRating'] ?? 0).toDouble(),
        ));
      }

      // Load top products
      final productSales = <String, Map<String, dynamic>>{};
      final orderItemsQuery = await _firestore.collection('order_items').get();
      
      for (var doc in orderItemsQuery.docs) {
        final data = doc.data();
        final productName = data['productName'] ?? 'Unknown';
        final quantity = data['quantity'] ?? 0;
        final price = data['price'] ?? 0;
        final revenue = quantity * price;

        if (!productSales.containsKey(productName)) {
          productSales[productName] = {
            'sales': 0,
            'revenue': 0.0,
          };
        }

        productSales[productName]!['sales'] += quantity;
        productSales[productName]!['revenue'] += revenue;
      }

      _topProducts.clear();
      productSales.forEach((name, stats) {
        _topProducts.add(ProductData(
          name: name,
          sales: stats['sales'],
          revenue: stats['revenue'],
        ));
      });

      _topProducts.sort((a, b) => b.sales.compareTo(a.sales));

    } catch (e) {
      print('Error loading analytics: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<List<UserGrowthData>> _calculateUserGrowth() async {
    final usersQuery = await _firestore
        .collection('users')
        .orderBy('createdAt')
        .get();

    final quarterlyStats = <String, Map<String, int>>{};
    final _ = DateTime.now();

    for (var doc in usersQuery.docs) {
      final data = doc.data();
      final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
      if (createdAt == null) continue;

      final quarter = _getQuarter(createdAt);
      final accountType = data['accountType'] ?? 'personal';
      
      if (!quarterlyStats.containsKey(quarter)) {
        quarterlyStats[quarter] = {'customers': 0, 'businesses': 0};
      }

      if (accountType == 'business') {
        quarterlyStats[quarter]!['businesses'] = (quarterlyStats[quarter]!['businesses'] ?? 0) + 1;
      } else {
        quarterlyStats[quarter]!['customers'] = (quarterlyStats[quarter]!['customers'] ?? 0) + 1;
      }
    }

    final sortedQuarters = quarterlyStats.keys.toList()
      ..sort((a, b) => _quarterToDate(a).compareTo(_quarterToDate(b)));

    _userGrowth.clear();
    for (var quarter in sortedQuarters.takeLast(4)) {
      final stats = quarterlyStats[quarter]!;
      _userGrowth.add(UserGrowthData(
        quarter,
        stats['customers'] ?? 0,
        stats['businesses'] ?? 0,
      ));
    }

    return _userGrowth;
  }

  String _getQuarter(DateTime date) {
    final quarter = ((date.month - 1) ~/ 3) + 1;
    return 'Q$quarter ${date.year}';
  }

  DateTime _quarterToDate(String quarter) {
    final parts = quarter.split(' ');
    final q = int.parse(parts[0].substring(1));
    final year = int.parse(parts[1]);
    final month = (q - 1) * 3 + 1;
    return DateTime(year, month);
  }

  Color _getCategoryColor(String category) {
    final colors = [
      AdminAppColors.primaryColor,
      AdminAppColors.secondaryColor,
      AdminAppColors.successColor,
      AdminAppColors.warningColor,
      AdminAppColors.infoColor,
    ];
    final index = category.hashCode % colors.length;
    return colors[index];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminAppColors.backgroundColor,
      body: Stack(
        children: [
          Row(
            children: [
              // Sidebar Navigation
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: _sidebarExpanded ? _sidebarWidth : 80,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    right: BorderSide(color: AdminAppColors.borderColor, width: 1),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(2, 0),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Logo Section
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: _sidebarExpanded ? 20 : 16,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: AdminAppColors.borderColor, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AdminAppColors.primaryColor, AdminAppColors.secondaryColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.admin_panel_settings,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          if (_sidebarExpanded) ...[
                            const SizedBox(width: 12),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Catbalogan',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AdminAppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Admin Panel',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AdminAppColors.textSecondary,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            IconButton(
                              icon: Icon(
                                Icons.arrow_back,
                                size: 16,
                                color: AdminAppColors.textSecondary,
                              ),
                              onPressed: () {
                                setState(() {
                                  _sidebarExpanded = false;
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Navigation Items
                    Expanded(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            children: _navigationItems.map((item) {
                              final isSelected = _selectedTab == item['pageIndex'];
                              return _buildSidebarItem(
                                icon: item['icon'] as IconData,
                                label: item['label'] as String,
                                isSelected: isSelected,
                                onTap: () => setState(() => _selectedTab = item['pageIndex'] as int),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),

                    // Admin Profile Section
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: _sidebarExpanded ? 20 : 16,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AdminAppColors.borderColor, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [AdminAppColors.primaryColor, AdminAppColors.secondaryColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          if (_sidebarExpanded) ...[
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Admin User',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AdminAppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'System Administrator',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AdminAppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.more_vert, color: AdminAppColors.textSecondary),
                              onPressed: () {
                                _showAdminMenu(context);
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              // Main Content Area
              Expanded(
                child: Column(
                  children: [
                    // Top Navigation Bar
                    _buildTopNavigationBar(),
                    
                    // Main Content
                    Expanded(
                      child: _buildCurrentPage(),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Arrow Button on Border
          if (!_sidebarExpanded)
            Positioned(
              left: 80 - 20,
              top: MediaQuery.of(context).size.height / 2 - 25,
              child: Container(
                width: 40,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(0),
                    right: Radius.circular(8),
                  ),
                  border: Border.all(
                    color: AdminAppColors.borderColor,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(2, 0),
                    ),
                  ],
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 16,
                  icon: const Icon(
                    Icons.arrow_forward,
                    color: AdminAppColors.textSecondary,
                  ),
                  onPressed: () {
                    setState(() {
                      _sidebarExpanded = true;
                    });
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCurrentPage() {
    if (_isLoading && _selectedTab == 0) {
      return const Center(child: CircularProgressIndicator());
    }

    switch (_selectedTab) {
      case 0:
        return _buildDashboardPage();
      case 1:
        return _buildAnalyticsPage();
      case 2:
        return _buildBusinessesPage();
      case 3:
        return _buildProductsPage();
      case 4:
        return _buildUsersPage();
      case 5:
        return _buildOrdersPage();
      case 6:
        return _buildTransactionsPage();
      case 7:
        return _buildReportsPage();
      case 8:
        return _buildSettingsPage();
      default:
        return _buildDashboardPage();
    }
  }

  Widget _buildDashboardPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section with Time Range Selector
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AdminAppColors.primaryColor, AdminAppColors.secondaryColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Platform Overview',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Real-time analytics for Catbalogan Business Hub',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 16, color: AdminAppColors.primaryColor),
                      const SizedBox(width: 8),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedTimeRange,
                          iconSize: 16,
                          style: const TextStyle(
                            color: AdminAppColors.primaryColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          onChanged: (value) {
                            setState(() {
                              _selectedTimeRange = value!;
                              _loadAnalyticsData();
                            });
                          },
                          items: ['This Week', 'This Month', 'This Quarter', 'This Year']
                              .map((range) {
                            return DropdownMenuItem(
                              value: range,
                              child: Text(range),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Stats Cards
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
            children: [
              _buildStatCard(
                title: 'Total Revenue',
                value: '₱${_totalRevenue.toStringAsFixed(2)}',
                change: '+12.5%',
                icon: Icons.attach_money_rounded,
                color: AdminAppColors.successColor,
              ),
              _buildStatCard(
                title: 'Total Users',
                value: '$_totalUsers',
                change: '+8.2%',
                icon: Icons.people_alt_rounded,
                color: AdminAppColors.infoColor,
              ),
              _buildStatCard(
                title: 'Active Businesses',
                value: '$_totalBusinesses',
                change: '+5.3%',
                icon: Icons.store_rounded,
                color: AdminAppColors.primaryColor,
              ),
              _buildStatCard(
                title: 'Total Orders',
                value: '$_totalOrders',
                change: '+15.7%',
                icon: Icons.shopping_cart_rounded,
                color: AdminAppColors.warningColor,
              ),
              _buildStatCard(
                title: 'Total Products',
                value: '$_totalProducts',
                change: '+9.1%',
                icon: Icons.shopping_bag,
                color: AdminAppColors.secondaryColor,
              ),
              _buildStatCard(
                title: 'Avg Order Value',
                value: '₱${_avgOrderValue.toStringAsFixed(2)}',
                change: '+4.3%',
                icon: Icons.trending_up,
                color: AdminAppColors.successColor,
              ),
              _buildStatCard(
                title: 'Conversion Rate',
                value: '${_conversionRate}%',
                change: '+2.1%',
                icon: Icons.bar_chart,
                color: AdminAppColors.infoColor,
              ),
              _buildStatCard(
                title: 'Platform Health',
                value: '100%',
                change: 'Stable',
                icon: Icons.health_and_safety,
                color: AdminAppColors.successColor,
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          // Charts Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    // Sales Chart
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AdminAppColors.borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Revenue Trend',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AdminAppColors.textPrimary,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.refresh),
                                onPressed: _loadAnalyticsData,
                                tooltip: 'Refresh Data',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 300,
                            child: _monthlySales.isEmpty
                                ? const Center(child: Text('No sales data available'))
                                : SfCartesianChart(
                                    primaryXAxis: CategoryAxis(),
                                    primaryYAxis: NumericAxis(
                                      labelFormat: '{value}',
                                      numberFormat: NumberFormat.currency(symbol: '₱', decimalDigits: 0),
                                    ),
                                    tooltipBehavior: TooltipBehavior(enable: true),
                                    series: <CartesianSeries>[
                                      LineSeries<SalesData, String>(
                                        dataSource: _monthlySales,
                                        xValueMapper: (SalesData sales, _) => sales.month,
                                        yValueMapper: (SalesData sales, _) => sales.amount,
                                        color: AdminAppColors.primaryColor,
                                        width: 3,
                                        markerSettings: const MarkerSettings(
                                          isVisible: true,
                                          shape: DataMarkerType.circle,
                                          borderWidth: 2,
                                          borderColor: Colors.white,
                                        ),
                                        name: 'Revenue',
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Top Businesses
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AdminAppColors.borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Top Performing Businesses',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AdminAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _topBusinesses.isEmpty
                              ? const Center(
                                  child: Text(
                                    'No business data available',
                                    style: TextStyle(color: AdminAppColors.textSecondary),
                                  ),
                                )
                              : Column(
                                  children: _topBusinesses.map((business) {
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: AdminAppColors.backgroundColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: AdminAppColors.primaryColor.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Icon(
                                              Icons.store,
                                              color: AdminAppColors.primaryColor,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  business.name,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: AdminAppColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '₱${business.revenue.toStringAsFixed(2)} • ${business.orders} orders',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: AdminAppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: AdminAppColors.primaryColor.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(Icons.star, size: 12, color: AdminAppColors.warningColor),
                                                const SizedBox(width: 4),
                                                Text(
                                                  business.rating.toStringAsFixed(1),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: AdminAppColors.textPrimary,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(width: 20),
              
              Expanded(
                flex: 1,
                child: Column(
                  children: [
                    // Category Distribution
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AdminAppColors.borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Product Categories',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AdminAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 300,
                            child: _categoryPerformance.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No category data available',
                                      style: TextStyle(color: AdminAppColors.textSecondary),
                                    ),
                                  )
                                : SfCircularChart(
                                    legend: const Legend(
                                      isVisible: true,
                                      overflowMode: LegendItemOverflowMode.wrap,
                                      position: LegendPosition.bottom,
                                    ),
                                    series: <CircularSeries>[
                                      PieSeries<CategoryData, String>(
                                        dataSource: _categoryPerformance,
                                        xValueMapper: (CategoryData data, _) => data.category,
                                        yValueMapper: (CategoryData data, _) => data.percentage,
                                        pointColorMapper: (CategoryData data, _) => data.color,
                                        dataLabelSettings: const DataLabelSettings(
                                          isVisible: true,
                                          labelPosition: ChartDataLabelPosition.inside,
                                          textStyle: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Top Products
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AdminAppColors.borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Top Selling Products',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AdminAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _topProducts.isEmpty
                              ? const Center(
                                  child: Text(
                                    'No product data available',
                                    style: TextStyle(color: AdminAppColors.textSecondary),
                                  ),
                                )
                              : Column(
                                  children: _topProducts.take(5).map((product) {
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AdminAppColors.backgroundColor,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: AdminAppColors.successColor.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Icon(
                                              Icons.shopping_bag,
                                              color: AdminAppColors.successColor,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  product.name,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: AdminAppColors.textPrimary,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${product.sales} sales • ₱${product.revenue.toStringAsFixed(2)}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: AdminAppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          // Platform Metrics
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Platform Performance Metrics',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AdminAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 4,
                  crossAxisSpacing: 20,
                  mainAxisSpacing: 20,
                  children: [
                    _buildMetricCard(
                      'Order Fulfillment Rate',
                      '98.5%',
                      AdminAppColors.successColor,
                      Icons.check_circle,
                    ),
                    _buildMetricCard(
                      'Customer Satisfaction',
                      '4.8/5',
                      AdminAppColors.warningColor,
                      Icons.star_rate,
                    ),
                    _buildMetricCard(
                      'Platform Uptime',
                      '99.9%',
                      AdminAppColors.successColor,
                      Icons.cloud_done,
                    ),
                    _buildMetricCard(
                      'Average Response Time',
                      '2.3s',
                      AdminAppColors.infoColor,
                      Icons.speed,
                    ),
                    _buildMetricCard(
                      'Repeat Purchase Rate',
                      '35.2%',
                      AdminAppColors.primaryColor,
                      Icons.repeat,
                    ),
                    _buildMetricCard(
                      'New User Growth',
                      '+24.8%',
                      AdminAppColors.successColor,
                      Icons.trending_up,
                    ),
                    _buildMetricCard(
                      'Business Verification',
                      '89%',
                      AdminAppColors.secondaryColor,
                      Icons.verified_user,
                    ),
                    _buildMetricCard(
                      'System Load',
                      '42%',
                      AdminAppColors.infoColor,
                      Icons.memory,
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Data Export Section
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Export Analytics Report',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AdminAppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Generate detailed reports for further analysis',
                      style: TextStyle(
                        fontSize: 14,
                        color: AdminAppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        // TODO: Implement CSV export
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminAppColors.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      icon: const Icon(Icons.download),
                      label: const Text('Export as CSV'),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        // TODO: Implement PDF export
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Export as PDF'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Advanced Analytics',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Detailed insights and analytics for your platform',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // User Growth Chart
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'User Growth Analysis',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AdminAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 400,
                  child: _userGrowth.isEmpty
                      ? const Center(child: Text('No user growth data available'))
                      : SfCartesianChart(
                          primaryXAxis: CategoryAxis(),
                          primaryYAxis: NumericAxis(),
                          series: <CartesianSeries>[
                            ColumnSeries<UserGrowthData, String>(
                              dataSource: _userGrowth,
                              xValueMapper: (UserGrowthData data, _) => data.quarter,
                              yValueMapper: (UserGrowthData data, _) => data.customers,
                              name: 'Customers',
                              color: AdminAppColors.primaryColor,
                            ),
                            ColumnSeries<UserGrowthData, String>(
                              dataSource: _userGrowth,
                              xValueMapper: (UserGrowthData data, _) => data.quarter,
                              yValueMapper: (UserGrowthData data, _) => data.businesses,
                              name: 'Businesses',
                              color: AdminAppColors.secondaryColor,
                            ),
                          ],
                          legend: const Legend(
                            isVisible: true,
                            position: LegendPosition.bottom,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessesPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Business Management',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Manage all registered businesses on the platform',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Business stats and management content
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('Business management content...'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product Management',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Manage all products listed on the platform',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Product management content
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('Product management content...'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'User Management',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Manage all platform users and their permissions',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // User management content
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('User management content...'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Management',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'View and manage all platform orders',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Order management content
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('Order management content...'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Transaction History',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'View all financial transactions on the platform',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Transaction content
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('Transaction history content...'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'System Reports',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Generate and view detailed system reports',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Reports content
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('System reports content...'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'System Settings',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AdminAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Configure platform settings and preferences',
            style: TextStyle(
              fontSize: 16,
              color: AdminAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Settings content
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminAppColors.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('System settings content...'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      hoverColor: AdminAppColors.primaryColor.withOpacity(0.05),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: EdgeInsets.symmetric(
          horizontal: _sidebarExpanded ? 12 : 8,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AdminAppColors.primaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(color: AdminAppColors.primaryColor.withOpacity(0.3))
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AdminAppColors.primaryColor : AdminAppColors.textSecondary,
            ),
            if (_sidebarExpanded) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected ? AdminAppColors.primaryColor : AdminAppColors.textSecondary,
                  ),
                ),
              ),
              if (isSelected)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AdminAppColors.primaryColor,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTopNavigationBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: AdminAppColors.borderColor, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Page Title
          Expanded(
            child: Text(
              _getPageTitle(),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AdminAppColors.textPrimary,
              ),
            ),
          ),
          
          // Search Bar
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              margin: const EdgeInsets.only(right: 24),
              child: _buildSearchBar(),
            ),
          ),
          
          // Refresh Button
          _buildActionButton(Icons.refresh, 'Refresh Data', _loadAnalyticsData),
          const SizedBox(width: 16),
          
          // Notifications
          _buildActionButton(Icons.notifications_outlined, 'Notifications', () {}),
          const SizedBox(width: 16),
          
          // Quick Actions Dropdown
          PopupMenuButton(
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'quick_stats',
                child: ListTile(
                  leading: Icon(Icons.bar_chart),
                  title: Text('Quick Stats'),
                ),
              ),
              const PopupMenuItem(
                value: 'export_data',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Export Data'),
                ),
              ),
              const PopupMenuItem(
                value: 'system_health',
                child: ListTile(
                  leading: Icon(Icons.health_and_safety),
                  title: Text('System Health'),
                ),
              ),
            ],
            onSelected: (value) {
              // Handle selection
            },
            child: _buildActionButton(Icons.more_vert, 'More Actions', () {}),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String change,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminAppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: change.startsWith('+') 
                      ? AdminAppColors.successColor.withOpacity(0.1)
                      : AdminAppColors.dangerColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  change,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: change.startsWith('+') 
                        ? AdminAppColors.successColor
                        : AdminAppColors.dangerColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: AdminAppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AdminAppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminAppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: AdminAppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String tooltip, VoidCallback onPressed) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(10),
          hoverColor: AdminAppColors.primaryColor.withOpacity(0.05),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey[50],
              border: Border.all(color: AdminAppColors.borderColor),
            ),
            child: Icon(
              icon,
              size: 20,
              color: AdminAppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminAppColors.borderColor),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: AdminAppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search reports, users, or businesses...',
                border: InputBorder.none,
                hintStyle: TextStyle(
                  color: AdminAppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              style: const TextStyle(
                fontSize: 14,
                color: AdminAppColors.textPrimary,
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: Icon(Icons.clear, size: 18, color: AdminAppColors.textSecondary),
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
            ),
        ],
      ),
    );
  }

  String _getPageTitle() {
    switch (_selectedTab) {
      case 0:
        return 'Admin Dashboard';
      case 1:
        return 'Analytics';
      case 2:
        return 'Business Management';
      case 3:
        return 'Product Management';
      case 4:
        return 'User Management';
      case 5:
        return 'Order Management';
      case 6:
        return 'Transactions';
      case 7:
        return 'Reports';
      case 8:
        return 'System Settings';
      default:
        return 'Admin Dashboard';
    }
  }

  void _showAdminMenu(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Options'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Edit Profile'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to profile edit
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedTab = 8);
              },
            ),
            ListTile(
              leading: const Icon(Icons.help),
              title: const Text('Help & Support'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to help
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Logout', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _confirmLogout(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout from admin panel?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => LoginPage(
                    onLoginSuccess: () {},
                  ),
                ),
              );
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

extension on List<String> {
  takeLast(int i) {}
}

// Data models for charts
class SalesData {
  final String month;
  final double amount;

  SalesData(this.month, this.amount);
}

class UserGrowthData {
  final String quarter;
  final int customers;
  final int businesses;

  UserGrowthData(this.quarter, this.customers, this.businesses);
}

class CategoryData {
  final String category;
  final double percentage;
  final Color color;

  CategoryData(this.category, this.percentage, this.color);
}

class BusinessData {
  final String name;
  final double revenue;
  final int orders;
  final double rating;

  BusinessData({
    required this.name,
    required this.revenue,
    required this.orders,
    required this.rating,
  });
}

class ProductData {
  final String name;
  final int sales;
  final double revenue;

  ProductData({
    required this.name,
    required this.sales,
    required this.revenue,
  });
}