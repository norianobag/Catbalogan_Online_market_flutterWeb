import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart' as models;
import 'user_dashboard.dart';
import 'user_store_directory_page.dart';
import 'user_products_page.dart';
import 'user_trending_page.dart';
import 'user_saved_page.dart';
import 'user_orders_page.dart';
import 'user_deals_page.dart';
import 'user_map_view_page.dart';
import 'user_profile_page.dart';
import 'user_notification_page.dart';
import 'user_cart_page.dart';

// Wallet Service Class
class WalletService {
  static const String _walletBalanceKey = 'wallet_balance';
  static const double _initialBalance = 10000.00;

  static Future<double> getWalletBalance() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_walletBalanceKey) ?? _initialBalance;
  }

  static Future<void> setWalletBalance(double balance) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_walletBalanceKey, balance);
  }

  static Future<void> deductFromWallet(double amount) async {
    final currentBalance = await getWalletBalance();
    final newBalance = currentBalance - amount;
    if (newBalance >= 0) {
      await setWalletBalance(newBalance);
    } else {
      throw Exception('Insufficient wallet balance');
    }
  }

  static Future<void> addToWallet(double amount) async {
    final currentBalance = await getWalletBalance();
    await setWalletBalance(currentBalance + amount);
  }

  static Future<void> resetWallet() async {
    await setWalletBalance(_initialBalance);
  }
}

// Professional color palette
class AppColors {
  static const Color primaryColor = Color(0xFF1A5D1A);
  static const Color secondaryColor = Color(0xFF2E8B2E);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color textPrimary = Color(0xFF212529);
  static const Color textSecondary = Color(0xFF6C757D);
  static const Color borderColor = Color(0xFFE9ECEF);
  static const Color walletColor = Color(0xFF1E88E5);
}

class CatbaloganHubLayout extends StatefulWidget {
  final Function(models.Product) onAddToCart;
  final VoidCallback? onBack;
  final VoidCallback? onLogout;

  const CatbaloganHubLayout({
    super.key,
    required this.onAddToCart,
    this.onBack,
    this.onLogout, required String sellerName,
  });

  @override
  State<CatbaloganHubLayout> createState() => _CatbaloganHubLayoutState();
}

class _CatbaloganHubLayoutState extends State<CatbaloganHubLayout> {
  final TextEditingController _searchController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  int _selectedTab = 0;
  double _sidebarWidth = 280;
  bool _sidebarExpanded = true;
  bool _showFilterPanel = false;
  bool _sidebarPinned = true;
  int _cartItemCount = 0;
  int _unreadNotificationCount = 0;
  String _userFullName = 'Loading...';
  String _userEmail = '';
  
  // Wallet state
  double _walletBalance = 10000.00;
  bool _isLoadingWallet = true;

  // Navigation items with page mapping
  final List<Map<String, dynamic>> _navigationItems = [
    {
      'icon': Icons.dashboard,
      'label': 'Dashboard',
      'pageIndex': 0,
    },
    {
      'icon': Icons.store,
      'label': 'Store Directory',
      'pageIndex': 1,
    },
    {
      'icon': Icons.shopping_bag,
      'label': 'Products',
      'pageIndex': 2,
    },
    {
      'icon': Icons.trending_up,
      'label': 'Trending',
      'pageIndex': 3,
    },
    {
      'icon': Icons.favorite_border,
      'label': 'Saved',
      'pageIndex': 4,
    },
    {
      'icon': Icons.history,
      'label': 'Orders',
      'pageIndex': 5,
    },
    {
      'icon': Icons.local_offer,
      'label': 'Deals',
      'pageIndex': 6,
    },
    {
      'icon': Icons.map,
      'label': 'Map View',
      'pageIndex': 7,
    },
    {
      'icon': Icons.notifications,
      'label': 'Notifications',
      'pageIndex': 8,
    },
    {
      'icon': Icons.shopping_cart,
      'label': 'Cart',
      'pageIndex': 9,
    },
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _loadWalletBalance();
    _loadCartItemCount();
    _loadNotificationCount();
    _loadUserProfile();
    _setupAuthListener();
  }

  Future<void> _loadWalletBalance() async {
    try {
      setState(() {
        _isLoadingWallet = true;
      });
      final balance = await WalletService.getWalletBalance();
      setState(() {
        _walletBalance = balance;
        _isLoadingWallet = false;
      });
    } catch (e) {
      print('Error loading wallet: $e');
      setState(() {
        _isLoadingWallet = false;
      });
    }
  }

  Future<void> _updateWalletBalance(double amount) async {
    try {
      await WalletService.setWalletBalance(amount);
      setState(() {
        _walletBalance = amount;
      });
    } catch (e) {
      print('Error updating wallet: $e');
    }
  }

  Future<void> _deductFromWallet(double amount) async {
    try {
      await WalletService.deductFromWallet(amount);
      final newBalance = await WalletService.getWalletBalance();
      setState(() {
        _walletBalance = newBalance;
      });
    } catch (e) {
      print('Error deducting from wallet: $e');
      rethrow;
    }
  }

  Future<void> _addToWallet(double amount) async {
    try {
      await WalletService.addToWallet(amount);
      final newBalance = await WalletService.getWalletBalance();
      setState(() {
        _walletBalance = newBalance;
      });
    } catch (e) {
      print('Error adding to wallet: $e');
    }
  }

  Future<void> _resetWallet() async {
    try {
      await WalletService.resetWallet();
      final newBalance = await WalletService.getWalletBalance();
      setState(() {
        _walletBalance = newBalance;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Wallet reset to ₱${newBalance.toStringAsFixed(2)}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error resetting wallet: $e');
    }
  }

  void _setupAuthListener() {
    _auth.authStateChanges().listen((User? user) {
      if (user != null) {
        // User is signed in
        _loadCartItemCount();
        _loadNotificationCount();
        _loadUserProfile();
      } else {
        // User is signed out
        setState(() {
          _cartItemCount = 0;
          _unreadNotificationCount = 0;
          _userFullName = 'Please Login';
          _userEmail = '';
        });
      }
    });
  }

  Future<void> _loadUserProfile() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() {
          _userFullName = 'Please Login';
          _userEmail = '';
        });
        return;
      }

      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        final fullName = data['fullName'] ?? 
                         data['name'] ?? 
                         data['displayName'] ?? 
                         '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'.trim();
        final email = data['email'] ?? user.email ?? '';
        
        setState(() {
          _userFullName = fullName.isNotEmpty ? fullName : user.displayName ?? 'User';
          _userEmail = email.isNotEmpty ? email : user.email ?? '';
        });
      } else {
        setState(() {
          _userFullName = user.displayName ?? user.email?.split('@').first ?? 'User';
          _userEmail = user.email ?? '';
        });
        
        await _createUserDocument(user);
      }
    } catch (e) {
      print('Error loading user profile: $e');
      final user = _auth.currentUser;
      setState(() {
        _userFullName = user?.displayName ?? user?.email?.split('@').first ?? 'User';
        _userEmail = user?.email ?? '';
      });
    }
  }

  Future<void> _createUserDocument(User user) async {
    try {
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'fullName': user.displayName ?? user.email?.split('@').first ?? 'User',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'userType': 'customer',
      });
    } catch (e) {
      print('Error creating user document: $e');
    }
  }

  Future<void> _loadCartItemCount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() => _cartItemCount = 0);
        return;
      }

      final cartSnapshot = await _firestore
          .collection('cart')
          .where('userId', isEqualTo: user.uid)
          .where('isActive', isEqualTo: true)
          .get();

      int totalQuantity = 0;
      for (var doc in cartSnapshot.docs) {
        final data = doc.data();
        final quantity = data['quantity'] as int? ?? 1;
        totalQuantity += quantity;
      }

      setState(() {
        _cartItemCount = totalQuantity;
      });
    } catch (e) {
      print('Error loading cart count: $e');
      setState(() => _cartItemCount = 0);
    }
  }

  Future<void> _loadNotificationCount() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        setState(() => _unreadNotificationCount = 0);
        return;
      }

      final notificationsSnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: user.uid)
          .where('isRead', isEqualTo: false)
          .get();

      setState(() {
        _unreadNotificationCount = notificationsSnapshot.docs.length;
      });
    } catch (e) {
      print('Error loading notification count: $e');
    }
  }

  Future<void> _addToCartWithFirebase(models.Product product) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please login to add items to cart'),
            backgroundColor: AppColors.primaryColor,
            action: SnackBarAction(
              label: 'Login',
              onPressed: () {
                // Navigate to login page
              },
            ),
          ),
        );
        return;
      }

      final existingCartItem = await _firestore
          .collection('cart')
          .where('userId', isEqualTo: user.uid)
          .where('productId', isEqualTo: product.id)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (existingCartItem.docs.isNotEmpty) {
        final docId = existingCartItem.docs.first.id;
        final currentQuantity = existingCartItem.docs.first.data()['quantity'] ?? 1;
        
        await _firestore.collection('cart').doc(docId).update({
          'quantity': currentQuantity + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _firestore.collection('cart').add({
          'userId': user.uid,
          'productId': product.id,
          'name': product.name,
          'description': product.description,
          'price': product.price,
          'imageUrl': product.imageUrl,
          'category': product.category,
          'seller': product.sellerName,
          'storeId': product.storeId,
          'storeName': product.storeName,
          'quantity': 1,
          'isInStock': product.isInStock,
          'isActive': true,
          'addedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await _loadCartItemCount();
      widget.onAddToCart(product);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} added to cart!'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryColor,
          action: SnackBarAction(
            label: 'View Cart',
            textColor: Colors.white,
            onPressed: () {
              setState(() => _selectedTab = 9);
            },
          ),
        ),
      );
    } catch (e) {
      print('Error adding to cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add to cart: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _handleCartItemAdded() {
    _loadCartItemCount();
  }

  void _handleNotificationsRead() {
    _loadNotificationCount();
  }

  // New function to handle payment callback from OrdersPage
  Future<void> _handlePaymentSuccess(double amount) async {
    try {
      await _deductFromWallet(amount);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment successful! ₱${amount.toStringAsFixed(2)} deducted from wallet.'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
      // Reload wallet balance
      await _loadWalletBalance();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment processed but wallet update failed: $e'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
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
                    right: BorderSide(color: AppColors.borderColor, width: 1),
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
                          bottom: BorderSide(color: AppColors.borderColor, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.primaryColor, AppColors.secondaryColor],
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
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Catbalogan',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Business Hub',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                          ] else ...[
                            const Spacer(),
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
                              final isNotification = item['pageIndex'] == 8;
                              final isCart = item['pageIndex'] == 9;
                              
                              return Stack(
                                children: [
                                  _buildSidebarItem(
                                    icon: item['icon'] as IconData,
                                    label: item['label'] as String,
                                    isSelected: isSelected,
                                    onTap: () => setState(() => _selectedTab = item['pageIndex'] as int),
                                  ),
                                  if (isNotification && _unreadNotificationCount > 0 && _sidebarExpanded)
                                    Positioned(
                                      right: 8,
                                      top: 8,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 2),
                                        ),
                                        child: Center(
                                          child: Text(
                                            _unreadNotificationCount > 9 ? '9+' : _unreadNotificationCount.toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (isCart && _cartItemCount > 0 && _sidebarExpanded)
                                    Positioned(
                                      right: 8,
                                      top: 8,
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 2),
                                        ),
                                        child: Center(
                                          child: Text(
                                            _cartItemCount > 9 ? '9+' : _cartItemCount.toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),

                    // User Profile Section
                    Container(
                      padding: EdgeInsets.symmetric(
                        vertical: 16,
                        horizontal: _sidebarExpanded ? 20 : 16,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.borderColor, width: 1),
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
                                colors: [AppColors.primaryColor, AppColors.secondaryColor],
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
                                    _userFullName,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (_userEmail.isNotEmpty)
                                    Text(
                                      _userEmail,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    )
                                  else
                                    const Text(
                                      'User Account',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.more_vert, color: AppColors.textSecondary),
                              onPressed: () {
                                _navigateToProfilePage();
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

          // Arrow Button on Border for Pin/Unpin
          Positioned(
            left: _sidebarExpanded ? _sidebarWidth - 20 : 80 - 20,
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
                  color: AppColors.borderColor,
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
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!_sidebarExpanded)
                    IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 16,
                      icon: const Icon(
                        Icons.arrow_forward,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () {
                        setState(() {
                          _sidebarExpanded = true;
                          _sidebarPinned = true;
                        });
                      },
                    ),
                  
                  if (_sidebarExpanded)
                    IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 16,
                      icon: const Icon(
                        Icons.arrow_back,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () {
                        if (_sidebarPinned) {
                          setState(() {
                            _sidebarPinned = false;
                            _sidebarExpanded = false;
                          });
                        } else {
                          setState(() {
                            _sidebarExpanded = false;
                          });
                        }
                      },
                    ),
                ],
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
        return DashboardPage(
          onAddToCart: _addToCartWithFirebase,
          onLogout: widget.onLogout ?? () {}, 
          sellerName: _userFullName,
          walletBalance: _walletBalance,
          onWalletUpdate: _loadWalletBalance,
        );
      case 1:
        return StoreDirectoryPage(onAddToCart: _addToCartWithFirebase);
      case 2:
        return ProductsPage(
          onAddToCart: (product) => _addToCartWithFirebase(product as models.Product),
          sellerName: _userFullName,
          sellerId: '',
          walletBalance: _walletBalance,
        );
      case 3:
        return TrendingPage(
          onAddToCart: _addToCartWithFirebase, 
          sellerName: _userFullName,
          walletBalance: _walletBalance,
        );
      case 4:
        return SavedPage(
          onAddToCart: _addToCartWithFirebase, 
          sellerName: _userFullName, 
          onCartUpdated: () {  },
          walletBalance: _walletBalance,
        );
      case 5:
        return OrdersPage(
          walletBalance: _walletBalance,
          onPaymentSuccess: _handlePaymentSuccess,
          onWalletUpdate: _loadWalletBalance,
        );
      case 6:
        return const DealsPage();
      case 7:
        return const MapViewPage();
      case 8:
        return NotificationPage(onNotificationsRead: _handleNotificationsRead);
      case 9:
        return CartPage(
          onCartUpdated: _handleCartItemAdded,
          walletBalance: _walletBalance,
        );
      default:
        return DashboardPage(
          onAddToCart: _addToCartWithFirebase,
          onLogout: widget.onLogout ?? () {}, 
          sellerName: _userFullName,
          walletBalance: _walletBalance,
          onWalletUpdate: _loadWalletBalance,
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
      hoverColor: AppColors.primaryColor.withOpacity(0.05),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        padding: EdgeInsets.symmetric(
          horizontal: _sidebarExpanded ? 12 : 8,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: isSelected
              ? Border.all(color: AppColors.primaryColor.withOpacity(0.3))
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AppColors.primaryColor : AppColors.textSecondary,
            ),
            if (_sidebarExpanded) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected ? AppColors.primaryColor : AppColors.textSecondary,
                  ),
                ),
              ),
              if (isSelected)
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryColor,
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
          bottom: BorderSide(color: AppColors.borderColor, width: 1),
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
                color: AppColors.textPrimary,
              ),
            ),
          ),
          
          // Wallet Balance Display
          if (_selectedTab != 5) // Don't show in Orders page (it's already shown there)
            Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.walletColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.walletColor.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet,
                    size: 16,
                    color: AppColors.walletColor,
                  ),
                  const SizedBox(width: 8),
                  if (_isLoadingWallet)
                    const SizedBox(
                      width: 60,
                      height: 16,
                      child: Center(
                        child: SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.walletColor,
                          ),
                        ),
                      ),
                    )
                  else
                    Text(
                      '₱${_walletBalance.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.walletColor,
                      ),
                    ),
                ],
              ),
            ),
          
          // Search Bar (only for certain pages)
          if (_selectedTab == 1 || _selectedTab == 2 || _selectedTab == 3)
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 600),
                margin: const EdgeInsets.only(right: 24),
                child: _buildSearchBar(),
              ),
            ),
          
          // Action Icons with badges
          Stack(
            children: [
              _buildActionButton(Icons.notifications_outlined, 'Notifications', () {
                setState(() => _selectedTab = 8);
              }),
              if (_unreadNotificationCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        _unreadNotificationCount > 9 ? '9+' : _unreadNotificationCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          
          Stack(
            children: [
              _buildActionButton(Icons.shopping_cart_outlined, 'Cart', () {
                setState(() => _selectedTab = 9);
              }),
              if (_cartItemCount > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Center(
                      child: Text(
                        _cartItemCount > 9 ? '9+' : _cartItemCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          
          _buildActionButton(Icons.mail_outline, 'Messages', () {}),
          const SizedBox(width: 16),
          
          // Filter Button (only for certain pages)
          if (_selectedTab == 1 || _selectedTab == 2)
            _buildActionButton(Icons.filter_list, 'Filters', () {
              setState(() {
                _showFilterPanel = !_showFilterPanel;
              });
            }),
          
          const SizedBox(width: 24),
          
          // User Avatar
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'wallet',
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet, color: AppColors.walletColor),
                  title: const Text('Wallet Balance'),
                  subtitle: _isLoadingWallet
                      ? const SizedBox(
                          height: 20,
                          child: Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        )
                      : Text(
                          '₱${_walletBalance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.walletColor,
                          ),
                        ),
                ),
              ),
              const PopupMenuItem(
                value: 'profile',
                child: ListTile(
                  leading: Icon(Icons.person),
                  title: Text('Profile'),
                ),
              ),
              const PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  leading: Icon(Icons.settings),
                  title: Text('Settings'),
                ),
              ),
              PopupMenuItem(
                value: 'notifications',
                child: ListTile(
                  leading: const Icon(Icons.notifications),
                  title: const Text('Notifications'),
                  trailing: _unreadNotificationCount > 0
                      ? Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              _unreadNotificationCount > 9 ? '9+' : _unreadNotificationCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              PopupMenuItem(
                value: 'cart',
                child: ListTile(
                  leading: const Icon(Icons.shopping_cart),
                  title: const Text('Cart'),
                  trailing: _cartItemCount > 0
                      ? Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              _cartItemCount > 9 ? '9+' : _cartItemCount.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              PopupMenuItem(
                value: 'reset_wallet',
                child: ListTile(
                  leading: const Icon(Icons.refresh, color: Colors.orange),
                  title: const Text('Reset Wallet'),
                  subtitle: const Text('Reset to ₱10,000'),
                ),
              ),
              const PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  leading: Icon(Icons.logout),
                  title: Text('Logout'),
                ),
              ),
            ],
            onSelected: (value) {
              if (value == 'profile') {
                _navigateToProfilePage();
              } else if (value == 'notifications') {
                setState(() => _selectedTab = 8);
              } else if (value == 'cart') {
                setState(() => _selectedTab = 9);
              } else if (value == 'reset_wallet') {
                _showResetWalletDialog();
              } else if (value == 'wallet') {
                _showWalletInfoDialog();
              } else if (value == 'logout') {
                widget.onLogout?.call();
              }
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primaryColor, AppColors.secondaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryColor.withOpacity(0.3),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(
                Icons.person,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getPageTitle() {
    switch (_selectedTab) {
      case 0:
        return 'Dashboard';
      case 1:
        return 'Store Directory';
      case 2:
        return 'Products Marketplace';
      case 3:
        return 'Trending Now';
      case 4:
        return 'Saved Items';
      case 5:
        return 'Order History';
      case 6:
        return 'Special Deals';
      case 7:
        return 'Business Map';
      case 8:
        return 'Notifications';
      case 9:
        return 'Shopping Cart';
      default:
        return 'Dashboard';
    }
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
          hoverColor: AppColors.primaryColor.withOpacity(0.05),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey[50],
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Icon(
              icon,
              size: 20,
              color: AppColors.textSecondary,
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
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: _getSearchHint(),
                border: InputBorder.none,
                hintStyle: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: Icon(Icons.clear, size: 18, color: AppColors.textSecondary),
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
            ),
          Container(
            width: 1,
            height: 20,
            color: AppColors.borderColor,
          ),
          const SizedBox(width: 8),
          Icon(Icons.mic, color: AppColors.textSecondary, size: 20),
        ],
      ),
    );
  }

  String _getSearchHint() {
    switch (_selectedTab) {
      case 1:
        return 'Search stores, categories, or products...';
      case 2:
        return 'Search local products by name or category...';
      case 3:
        return 'Search trending items...';
      default:
        return 'Search...';
    }
  }

  void _showResetWalletDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Wallet'),
        content: const Text('Are you sure you want to reset your wallet balance to ₱10,000? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _resetWallet();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reset Wallet'),
          ),
        ],
      ),
    );
  }

  void _showWalletInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.account_balance_wallet, color: AppColors.walletColor),
            SizedBox(width: 12),
            Text('Wallet Information'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWalletInfoRow('Current Balance', '₱${_walletBalance.toStringAsFixed(2)}', AppColors.walletColor),
            const SizedBox(height: 12),
            _buildWalletInfoRow('Initial Balance', '₱10,000.00', Colors.grey),
            const SizedBox(height: 12),
            _buildWalletInfoRow('Total Spent', '₱${(10000.00 - _walletBalance).toStringAsFixed(2)}', Colors.orange),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Use your wallet balance to pay for orders. The wallet resets to ₱10,000 when you reset it.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showResetWalletDialog();
            },
            child: const Text('Reset Wallet'),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletInfoRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  void _navigateToProfilePage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfilePage(
          onLogout: widget.onLogout ?? () {},
          onAddToCart: _addToCartWithFirebase,
          userFullName: _userFullName,
          userEmail: _userEmail,
          walletBalance: _walletBalance,
          onWalletUpdate: _loadWalletBalance,
        ),
      ),
    );
  }
}