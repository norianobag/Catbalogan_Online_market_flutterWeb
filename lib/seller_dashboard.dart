import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'seller_models.dart';

class SellerDashboard extends StatefulWidget {
  final String sellerId;
  final StoreInfo storeInfo;

  const SellerDashboard({
    super.key,
    required this.sellerId,
    required this.storeInfo,
  });

  @override
  State<SellerDashboard> createState() => _SellerDashboardState();
}

class _SellerDashboardState extends State<SellerDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Dashboard stats
  double _todaySales = 0.0;
  int _totalOrders = 0;
  int _totalProducts = 0;
  int _lowStockCount = 0;
  
  // Chart data
  List<SalesData> _weeklySales = [];
  List<ProductSalesData> _topProducts = [];
  List<CategoryData> _categorySales = [];
  
  // Recent orders
  List<SellerOrder> _recentOrders = [];
  
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      // Calculate today's date range
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

      // Load today's sales
      final todaySalesQuery = await _firestore
          .collection('orders')
          .where('sellerId', isEqualTo: widget.sellerId)
          .where('orderDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('orderDate', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .where('status', isEqualTo: 'Completed')
          .get();

      _todaySales = todaySalesQuery.docs.fold(0.0, (sum, doc) {
        final data = doc.data();
        return sum + (data['totalAmount'] ?? 0).toDouble();
      });

      // Load total orders
      final ordersQuery = await _firestore
          .collection('orders')
          .where('sellerId', isEqualTo: widget.sellerId)
          .get();

      _totalOrders = ordersQuery.docs.length;

      // Load products
      final productsQuery = await _firestore
          .collection('products')
          .where('sellerId', isEqualTo: widget.sellerId)
          .get();

      _totalProducts = productsQuery.docs.length;
      _lowStockCount = productsQuery.docs.where((doc) {
        final data = doc.data();
        return (data['stock'] ?? 0) <= 5 && (data['stock'] ?? 0) > 0;
      }).length;

      // Load recent orders
      final recentOrdersQuery = await _firestore
          .collection('orders')
          .where('sellerId', isEqualTo: widget.sellerId)
          .orderBy('orderDate', descending: true)
          .limit(5)
          .get();

      _recentOrders = recentOrdersQuery.docs
          .map((doc) => SellerOrder.fromFirestore(doc))
          .toList();

      // Load weekly sales data (last 7 days)
      final weekAgo = now.subtract(const Duration(days: 7));
      final weeklySalesQuery = await _firestore
          .collection('orders')
          .where('sellerId', isEqualTo: widget.sellerId)
          .where('orderDate', isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .where('status', isEqualTo: 'Completed')
          .get();

      // Group sales by day
      final Map<String, double> dailySales = {};
      for (var doc in weeklySalesQuery.docs) {
        final data = doc.data();
        final date = (data['orderDate'] as Timestamp).toDate();
        final day = _getDayName(date.weekday);
        final amount = (data['totalAmount'] ?? 0).toDouble();
        
        dailySales[day] = (dailySales[day] ?? 0) + amount;
      }

      _weeklySales = [
        SalesData('Mon', dailySales['Mon'] ?? 0),
        SalesData('Tue', dailySales['Tue'] ?? 0),
        SalesData('Wed', dailySales['Wed'] ?? 0),
        SalesData('Thu', dailySales['Thu'] ?? 0),
        SalesData('Fri', dailySales['Fri'] ?? 0),
        SalesData('Sat', dailySales['Sat'] ?? 0),
        SalesData('Sun', dailySales['Sun'] ?? 0),
      ];

      // Load top products
      final topProductsQuery = await _firestore
          .collection('order_items')
          .where('sellerId', isEqualTo: widget.sellerId)
          .get();

      final Map<String, Map<String, dynamic>> productStats = {};
      for (var doc in topProductsQuery.docs) {
        final data = doc.data();
        final productId = data['productId'];
        final productName = data['productName'];
        final quantity = data['quantity'] ?? 0;
        final price = data['price'] ?? 0;

        if (!productStats.containsKey(productId)) {
          productStats[productId] = {
            'name': productName,
            'sales': 0,
            'revenue': 0.0,
          };
        }

        productStats[productId]!['sales'] += quantity;
        productStats[productId]!['revenue'] += (price * quantity);
      }

      _topProducts = productStats.entries
          .map((entry) => ProductSalesData(
                entry.value['name'],
                entry.value['sales'],
                entry.value['revenue'],
              ))
          .toList()
        ..sort((a, b) => b.sales.compareTo(a.sales))
        ..take(5);

      // Load category sales
      final categoryQuery = await _firestore
          .collection('products')
          .where('sellerId', isEqualTo: widget.sellerId)
          .get();

      final Map<String, int> categoryCount = {};
      for (var doc in categoryQuery.docs) {
        final data = doc.data();
        final category = data['category'] ?? 'Uncategorized';
        categoryCount[category] = (categoryCount[category] ?? 0) + 1;
      }

      final totalCategories = categoryCount.values.fold(0, (sum, count) => sum + count);
      _categorySales = categoryCount.entries.map((entry) {
        final percentage = (entry.value / totalCategories * 100);
        return CategoryData(
          entry.key,
          percentage,
          _getCategoryColor(entry.key),
        );
      }).toList();

      setState(() => _isLoading = false);
    } catch (e) {
      print('Error loading dashboard data: $e');
      setState(() => _isLoading = false);
    }
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1: return 'Mon';
      case 2: return 'Tue';
      case 3: return 'Wed';
      case 4: return 'Thu';
      case 5: return 'Fri';
      case 6: return 'Sat';
      case 7: return 'Sun';
      default: return 'Mon';
    }
  }

  Color _getCategoryColor(String category) {
    final colors = [
      SellerAppColors.primaryColor,
      SellerAppColors.secondaryColor,
      SellerAppColors.accentColor,
      SellerAppColors.warningColor,
      SellerAppColors.infoColor,
      SellerAppColors.successColor,
    ];
    final index = category.hashCode % colors.length;
    return colors[index];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Section
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [SellerAppColors.primaryColor, SellerAppColors.secondaryColor],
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
                    Icons.store_mall_directory,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, ${widget.storeInfo.storeName}!',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage your ${widget.storeInfo.category} business efficiently.',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 14, color: SellerAppColors.primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        'Since ${widget.storeInfo.sinceYear}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SellerAppColors.primaryColor,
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
                title: 'Today\'s Sales',
                value: '₱${_todaySales.toStringAsFixed(2)}',
                change: '+15.5%',
                icon: Icons.attach_money_rounded,
                color: SellerAppColors.successColor,
              ),
              _buildStatCard(
                title: 'Total Orders',
                value: '$_totalOrders',
                change: '+8.2%',
                icon: Icons.shopping_cart_rounded,
                color: SellerAppColors.infoColor,
              ),
              _buildStatCard(
                title: 'Products',
                value: '$_totalProducts',
                change: '+3 New',
                icon: Icons.inventory_2_rounded,
                color: SellerAppColors.primaryColor,
              ),
              _buildStatCard(
                title: 'Stock Alert',
                value: '$_lowStockCount Items',
                change: 'Low Stock',
                icon: Icons.warning_amber_rounded,
                color: SellerAppColors.warningColor,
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
                        border: Border.all(color: SellerAppColors.borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Weekly Sales Performance',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: SellerAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 300,
                            child: SfCartesianChart(
                              primaryXAxis: CategoryAxis(),
                              primaryYAxis: NumericAxis(
                                labelFormat: '{value}',
                              ),
                              series: <CartesianSeries>[
                                ColumnSeries<SalesData, String>(
                                  dataSource: _weeklySales,
                                  xValueMapper: (SalesData sales, _) => sales.day,
                                  yValueMapper: (SalesData sales, _) => sales.amount,
                                  color: SellerAppColors.primaryColor,
                                  width: 0.6,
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
                        border: Border.all(color: SellerAppColors.borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Top Selling Products',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: SellerAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ..._topProducts.map((product) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: SellerAppColors.backgroundColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: SellerAppColors.primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.shopping_bag,
                                      color: SellerAppColors.primaryColor,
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
                                            color: SellerAppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${product.sales} sales • ₱${product.revenue.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: SellerAppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: SellerAppColors.successColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '#${_topProducts.indexOf(product) + 1}',
                                      style: TextStyle(
                                        color: SellerAppColors.successColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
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
                    // Recent Orders
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: SellerAppColors.borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Recent Orders',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: SellerAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ..._recentOrders.take(3).map((order) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: SellerAppColors.backgroundColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _getOrderStatusColor(order.status),
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        order.orderNumber,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: SellerAppColors.textPrimary,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _getOrderStatusColor(order.status).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          order.status,
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: _getOrderStatusColor(order.status),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    order.customerName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: SellerAppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '₱${order.totalAmount.toStringAsFixed(2)} • ${order.items.length} items',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: SellerAppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                // Navigate to orders page
                                // You'll need to implement navigation logic
                              },
                              child: Text(
                                'View All Orders',
                                style: TextStyle(
                                  color: SellerAppColors.primaryColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Category Sales
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: SellerAppColors.borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sales by Category',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: SellerAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 200,
                            child: _categorySales.isNotEmpty
                                ? SfCircularChart(
                                    legend: const Legend(
                                      isVisible: true,
                                      overflowMode: LegendItemOverflowMode.wrap,
                                    ),
                                    series: <CircularSeries>[
                                      PieSeries<CategoryData, String>(
                                        dataSource: _categorySales,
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
                                  )
                                : const Center(
                                    child: Text('No category data available'),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
        border: Border.all(color: SellerAppColors.borderColor),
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
                      ? SellerAppColors.successColor.withOpacity(0.1)
                      : SellerAppColors.dangerColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  change,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: change.startsWith('+') 
                        ? SellerAppColors.successColor
                        : SellerAppColors.dangerColor,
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
              color: SellerAppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: SellerAppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Color _getOrderStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return SellerAppColors.warningColor;
      case 'processing':
        return SellerAppColors.infoColor;
      case 'completed':
        return SellerAppColors.successColor;
      case 'cancelled':
        return SellerAppColors.dangerColor;
      default:
        return SellerAppColors.textSecondary;
    }
  }
}