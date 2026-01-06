import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'seller_models.dart';
import 'seller_dashboard.dart';
import 'seller_products.dart';
import 'seller_orders.dart';
import 'seller_analytics.dart';
import 'seller_inventory.dart';
import 'seller_messages.dart';
import 'seller_store_setup.dart';
import 'seller_settings.dart';
import 'login_page.dart';

class SellerLayout extends StatefulWidget {
  final String sellerId;
  final String sellerName;
  final String businessName;
  final String businessType;
  final String sinceYear;

  const SellerLayout({
    super.key,
    required this.sellerId,
    required this.sellerName,
    required this.businessName,
    this.businessType = 'General',
    this.sinceYear = '2024',
  });

  @override
  State<SellerLayout> createState() => _SellerLayoutState();
}

class _SellerLayoutState extends State<SellerLayout> {
  final TextEditingController _searchController = TextEditingController();
  int _selectedTab = 0;
  double _sidebarWidth = 280;
  bool _sidebarExpanded = true;
  
  // Firebase instances
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Store data
  StoreInfo? _storeInfo;
  bool _isLoading = true;

  // Navigation items
  final List<Map<String, dynamic>> _navigationItems = [
    {
      'icon': Icons.dashboard,
      'label': 'Dashboard',
      'pageIndex': 0,
    },
    {
      'icon': Icons.shopping_bag,
      'label': 'Products',
      'pageIndex': 1,
    },
    {
      'icon': Icons.receipt_long,
      'label': 'Orders',
      'pageIndex': 2,
    },
    {
      'icon': Icons.trending_up,
      'label': 'Analytics',
      'pageIndex': 3,
    },
    {
      'icon': Icons.inventory,
      'label': 'Inventory',
      'pageIndex': 4,
    },
    {
      'icon': Icons.message,
      'label': 'Messages',
      'pageIndex': 5,
    },
    {
      'icon': Icons.store,
      'label': 'Store Setup',
      'pageIndex': 6,
    },
    {
      'icon': Icons.settings,
      'label': 'Settings',
      'pageIndex': 7,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadStoreInfo();
  }

  Future<void> _loadStoreInfo() async {
    try {
      final storeSnapshot = await _firestore
          .collection('stores')
          .where('sellerId', isEqualTo: widget.sellerId)
          .limit(1)
          .get();

      if (storeSnapshot.docs.isNotEmpty) {
        setState(() {
          _storeInfo = StoreInfo.fromFirestore(storeSnapshot.docs.first);
          _isLoading = false;
        });
      } else {
        // Create default store info if doesn't exist
        _createDefaultStoreInfo();
      }
    } catch (e) {
      print('Error loading store info: $e');
      _createDefaultStoreInfo();
    }
  }

  Future<void> _createDefaultStoreInfo() async {
    final storeData = {
      'sellerId': widget.sellerId,
      'storeName': widget.businessName,
      'description': 'Local business in Catbalogan',
      'category': widget.businessType,
      'contactNumber': '',
      'email': _auth.currentUser?.email ?? '',
      'address': '',
      'businessType': widget.businessType,
      'sinceYear': widget.sinceYear,
      'logoUrl': '',
      'bannerUrl': '',
      'paymentMethods': ['Cash on Delivery', 'GCash'],
      'shippingSettings': {
        'deliveryFee': 50.0,
        'freeShippingThreshold': 500.0,
        'deliveryAreas': ['Catbalogan City'],
      },
      'notificationSettings': {
        'orderNotifications': true,
        'stockAlerts': true,
        'promotionNotifications': true,
      },
      'isActive': true,
      'rating': 0.0,
      'totalSales': 0,
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
    };

    try {
      final docRef = await _firestore.collection('stores').add(storeData);
      final storeSnapshot = await docRef.get();
      
      setState(() {
        _storeInfo = StoreInfo.fromFirestore(storeSnapshot);
        _isLoading = false;
      });
    } catch (e) {
      print('Error creating store info: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: SellerAppColors.backgroundColor,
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
                    right: BorderSide(color: SellerAppColors.borderColor, width: 1),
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
                          bottom: BorderSide(color: SellerAppColors.borderColor, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [SellerAppColors.primaryColor, SellerAppColors.secondaryColor],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.store,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          if (_sidebarExpanded) ...[
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _storeInfo?.storeName ?? widget.businessName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: SellerAppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Seller Dashboard',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: SellerAppColors.textSecondary,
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
                                color: SellerAppColors.textSecondary,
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

                    // Seller Profile Section
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: _sidebarExpanded ? 20 : 16,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: SellerAppColors.borderColor, width: 1),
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
                                colors: [SellerAppColors.primaryColor, SellerAppColors.secondaryColor],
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.sellerName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: SellerAppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Business Owner',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: SellerAppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.more_vert, color: SellerAppColors.textSecondary),
                              onPressed: () {
                                _showSellerMenu(context);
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
                    color: SellerAppColors.borderColor,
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
                    color: SellerAppColors.textSecondary,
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
    switch (_selectedTab) {
      case 0:
        return SellerDashboard(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
        );
      case 1:
        return SellerProducts(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!, onProductTapped: (SellerProduct ) {  },
        );
      case 2:
        return OrdersPage(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
        );
      case 3:
        return SellerAnalytics(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
        );
      case 4:
        return SellerInventory(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
        );
      case 5:
        return SellerMessages(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
        );
      case 6:
        return SellerStoreSetup(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
          onStoreUpdated: _loadStoreInfo,
        );
      case 7:
        return SellerSettings(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
          onLogout: _confirmLogout,
        );
      default:
        return SellerDashboard(
          sellerId: widget.sellerId,
          storeInfo: _storeInfo!,
        );
    }
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      hoverColor: SellerAppColors.primaryColor.withOpacity(0.05),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: EdgeInsets.symmetric(
          horizontal: _sidebarExpanded ? 12 : 8,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: isSelected ? SellerAppColors.primaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(color: SellerAppColors.primaryColor.withOpacity(0.3))
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? SellerAppColors.primaryColor : SellerAppColors.textSecondary,
            ),
            if (_sidebarExpanded) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected ? SellerAppColors.primaryColor : SellerAppColors.textSecondary,
                  ),
                ),
              ),
              if (isSelected)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: SellerAppColors.primaryColor,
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
          bottom: BorderSide(color: SellerAppColors.borderColor, width: 1),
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
                color: SellerAppColors.textPrimary,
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
          
          // Notifications
          _buildActionButton(Icons.notifications_outlined, 'Notifications', () {}),
          const SizedBox(width: 16),
          
          // Quick Actions
          PopupMenuButton(
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'add_product',
                child: ListTile(
                  leading: Icon(Icons.add),
                  title: Text('Add Product'),
                ),
              ),
              const PopupMenuItem(
                value: 'view_orders',
                child: ListTile(
                  leading: Icon(Icons.shopping_cart),
                  title: Text('View Orders'),
                ),
              ),
              const PopupMenuItem(
                value: 'generate_report',
                child: ListTile(
                  leading: Icon(Icons.bar_chart),
                  title: Text('Generate Report'),
                ),
              ),
            ],
            onSelected: (value) {
              if (value == 'add_product') {
                setState(() => _selectedTab = 1);
              } else if (value == 'view_orders') {
                setState(() => _selectedTab = 2);
              }
            },
            child: _buildActionButton(Icons.more_vert, 'More Actions', () {}),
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
          hoverColor: SellerAppColors.primaryColor.withOpacity(0.05),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey[50],
              border: Border.all(color: SellerAppColors.borderColor),
            ),
            child: Icon(
              icon,
              size: 20,
              color: SellerAppColors.textSecondary,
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
        border: Border.all(color: SellerAppColors.borderColor),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: SellerAppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products, orders, or customers...',
                border: InputBorder.none,
                hintStyle: TextStyle(
                  color: SellerAppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              style: const TextStyle(
                fontSize: 14,
                color: SellerAppColors.textPrimary,
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: Icon(Icons.clear, size: 18, color: SellerAppColors.textSecondary),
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
        return 'Seller Dashboard';
      case 1:
        return 'Product Management';
      case 2:
        return 'Order Management';
      case 3:
        return 'Business Analytics';
      case 4:
        return 'Inventory Management';
      case 5:
        return 'Customer Messages';
      case 6:
        return 'Store Setup';
      case 7:
        return 'Settings';
      default:
        return 'Seller Dashboard';
    }
  }

  void _showSellerMenu(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seller Options'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Edit Profile'),
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedTab = 7);
              },
            ),
            ListTile(
              leading: const Icon(Icons.store),
              title: const Text('Store Settings'),
              onTap: () {
                Navigator.pop(context);
                setState(() => _selectedTab = 6);
              },
            ),
            ListTile(
              leading: const Icon(Icons.help),
              title: const Text('Help & Support'),
              onTap: () {
                Navigator.pop(context);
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

  void _confirmLogout([BuildContext? context]) {
    showDialog(
      context: context ?? this.context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout from seller panel?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _auth.signOut();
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
