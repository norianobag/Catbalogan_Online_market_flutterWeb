import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'seller_models.dart';

class SellerAnalytics extends StatefulWidget {
  final String sellerId;
  final StoreInfo storeInfo;

  const SellerAnalytics({
    super.key,
    required this.sellerId,
    required this.storeInfo,
  });

  @override
  State<SellerAnalytics> createState() => _SellerAnalyticsState();
}

class _SellerAnalyticsState extends State<SellerAnalytics> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  double _monthlyRevenue = 0.0;
  double _averageOrderValue = 0.0;
  double _conversionRate = 0.0;
  int _totalCustomers = 0;
  
  List<SalesData> _monthlySales = [];
  List<ProductSalesData> _topProducts = [];
  List<CategoryData> _categorySales = [];
  
  bool _isLoading = true;
  String _timeRange = 'This Month';

  @override
  void initState() {
    super.initState();
    _loadAnalyticsData();
  }

  Future<void> _loadAnalyticsData() async {
    try {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

      // Load monthly sales
      final monthlySalesQuery = await _firestore
          .collection('orders')
          .where('sellerId', isEqualTo: widget.sellerId)
          .where('orderDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth))
          .where('orderDate', isLessThanOrEqualTo: Timestamp.fromDate(endOfMonth))
          .where('status', isEqualTo: 'Completed')
          .get();

      _monthlyRevenue = monthlySalesQuery.docs.fold(0.0, (sum, doc) {
        final data = doc.data();
        return sum + (data['totalAmount'] ?? 0).toDouble();
      });

      // Load all orders for calculations
      final allOrdersQuery = await _firestore
          .collection('orders')
          .where('sellerId', isEqualTo: widget.sellerId)
          .where('status', isEqualTo: 'Completed')
          .get();

      final totalOrders = allOrdersQuery.docs.length;
      final totalRevenue = allOrdersQuery.docs.fold(0.0, (sum, doc) {
        final data = doc.data();
        return sum + (data['totalAmount'] ?? 0).toDouble();
      });

      _averageOrderValue = totalOrders > 0 ? totalRevenue / totalOrders : 0;

      // Load unique customers
      final customers = <String>{};
      for (var doc in allOrdersQuery.docs) {
        final data = doc.data();
        customers.add(data['customerId']);
      }
      _totalCustomers = customers.length;

      // Calculate conversion rate (placeholder - in real app, you'd have view data)
      _conversionRate = 3.8;

      // Load monthly sales by day
      final salesByDay = <String, double>{};
      for (var doc in monthlySalesQuery.docs) {
        final data = doc.data();
        final date = (data['orderDate'] as Timestamp).toDate();
        final day = date.day.toString();
        final amount = (data['totalAmount'] ?? 0).toDouble();
        
        salesByDay[day] = (salesByDay[day] ?? 0) + amount;
      }

      // Create data for chart (last 30 days)
      final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
      _monthlySales = List.generate(daysInMonth, (index) {
        final day = (index + 1).toString();
        return SalesData(day, salesByDay[day] ?? 0);
      });

      // Load top products
      final orderItemsQuery = await _firestore
          .collection('order_items')
          .where('sellerId', isEqualTo: widget.sellerId)
          .get();

      final productStats = <String, Map<String, dynamic>>{};
      for (var doc in orderItemsQuery.docs) {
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
      final productsQuery = await _firestore
          .collection('products')
          .where('sellerId', isEqualTo: widget.sellerId)
          .get();

      final categoryStats = <String, double>{};
      for (var doc in productsQuery.docs) {
        final data = doc.data();
        final category = data['category'] ?? 'Uncategorized';
        categoryStats[category] = (categoryStats[category] ?? 0) + 1;
      }

      final totalProducts = productsQuery.docs.length;
      _categorySales = categoryStats.entries.map((entry) {
        final percentage = (entry.value / totalProducts * 100);
        return CategoryData(
          entry.key,
          percentage,
          _getCategoryColor(entry.key),
        );
      }).toList();

      setState(() => _isLoading = false);
    } catch (e) {
      print('Error loading analytics: $e');
      setState(() => _isLoading = false);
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
          const Text(
            'Business Analytics',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: SellerAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Detailed insights into your business performance',
            style: TextStyle(
              fontSize: 16,
              color: SellerAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Time Range Selector
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SellerAppColors.borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Time Range:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: SellerAppColors.textPrimary,
                  ),
                ),
                DropdownButton<String>(
                  value: _timeRange,
                  onChanged: (value) {
                    setState(() => _timeRange = value!);
                    _loadAnalyticsData(); // Reload data for new time range
                  },
                  items: ['This Month', 'Last Month', 'This Quarter', 'This Year']
                      .map((range) {
                    return DropdownMenuItem(
                      value: range,
                      child: Text(range),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Stats Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 4,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
            children: [
              _buildAnalyticsCard(
                title: 'Monthly Revenue',
                value: '₱${_monthlyRevenue.toStringAsFixed(2)}',
                change: '+12.5%',
                icon: Icons.attach_money,
                color: SellerAppColors.successColor,
              ),
              _buildAnalyticsCard(
                title: 'Average Order Value',
                value: '₱${_averageOrderValue.toStringAsFixed(2)}',
                change: '+8.3%',
                icon: Icons.shopping_cart,
                color: SellerAppColors.primaryColor,
              ),
              _buildAnalyticsCard(
                title: 'Total Customers',
                value: '$_totalCustomers',
                change: '+15.2%',
                icon: Icons.people,
                color: SellerAppColors.infoColor,
              ),
              _buildAnalyticsCard(
                title: 'Conversion Rate',
                value: '${_conversionRate.toStringAsFixed(1)}%',
                change: '+2.1%',
                icon: Icons.trending_up,
                color: SellerAppColors.accentColor,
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
                    // Revenue Chart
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Monthly Revenue Trend',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: SellerAppColors.textPrimary,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.refresh),
                                onPressed: _loadAnalyticsData,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 300,
                            child: SfCartesianChart(
                              primaryXAxis: CategoryAxis(),
                              primaryYAxis: NumericAxis(
                                labelFormat: '{value}',
                                numberFormat: NumberFormat.currency(symbol: '₱', decimalDigits: 0),
                              ),
                              tooltipBehavior: TooltipBehavior(enable: true),
                              series: <CartesianSeries>[
                                LineSeries<SalesData, String>(
                                  dataSource: _monthlySales,
                                  xValueMapper: (SalesData sales, _) => sales.day,
                                  yValueMapper: (SalesData sales, _) => sales.amount,
                                  color: SellerAppColors.primaryColor,
                                  width: 3,
                                  markerSettings: const MarkerSettings(
                                    isVisible: true,
                                    shape: DataMarkerType.circle,
                                    borderWidth: 2,
                                    borderColor: Colors.white,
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
                    // Category Distribution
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
                            'Product Categories',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: SellerAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 300,
                            child: _categorySales.isNotEmpty
                                ? SfCircularChart(
                                    legend: const Legend(
                                      isVisible: true,
                                      overflowMode: LegendItemOverflowMode.wrap,
                                      position: LegendPosition.bottom,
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
                                    child: Text(
                                      'No category data',
                                      style: TextStyle(
                                        color: SellerAppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Performance Metrics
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
                            'Performance Metrics',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: SellerAppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildMetricItem(
                            'Order Fulfillment Rate',
                            '98.5%',
                            SellerAppColors.successColor,
                          ),
                          _buildMetricItem(
                            'Customer Satisfaction',
                            '4.8/5',
                            SellerAppColors.warningColor,
                          ),
                          _buildMetricItem(
                            'Return Rate',
                            '2.3%',
                            SellerAppColors.infoColor,
                          ),
                          _buildMetricItem(
                            'Repeat Purchase Rate',
                            '35.2%',
                            SellerAppColors.accentColor,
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
          
          // Download Report
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SellerAppColors.borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Download Analytics Report',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: SellerAppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Export your sales and performance data for analysis',
                      style: TextStyle(
                        fontSize: 14,
                        color: SellerAppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    // TODO: Implement report generation
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SellerAppColors.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  icon: const Icon(Icons.download),
                  label: const Text('Download Report'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsCard({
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

  Widget _buildMetricItem(String label, String value, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SellerAppColors.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: SellerAppColors.textSecondary,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}