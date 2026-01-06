import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CartPage extends StatefulWidget {
  final VoidCallback onCartUpdated;
  final String? sellerId;

  const CartPage({
    super.key, 
    required this.onCartUpdated,
    this.sellerId, required double walletBalance,
  });

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  List<CartItem> _cartItems = [];
  double _subtotal = 0.0;
  double _shippingFee = 50.0;
  double _taxRate = 0.12;
  bool _isLoading = true;
  bool _isWeb = false;

  @override
  void initState() {
    super.initState();
    _loadCartItems();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mediaQuery = MediaQuery.of(context);
    _isWeb = mediaQuery.size.width >= 768;
  }

  Future<void> _loadCartItems() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final user = _auth.currentUser;
      if (user == null) {
        print('⚠️ No user logged in for cart');
        setState(() {
          _cartItems = [];
          _isLoading = false;
        });
        return;
      }

      print('🔍 Loading cart items for user: ${user.uid}');
      
      Query query = _firestore
          .collection('cart')
          .where('userId', isEqualTo: user.uid)
          .where('isActive', isEqualTo: true);

      // Filter by seller if provided
      if (widget.sellerId != null) {
        query = query.where('sellerId', isEqualTo: widget.sellerId);
        print('🔍 Filtering by seller ID: ${widget.sellerId}');
      }

      final cartSnapshot = await query.get();

      print('📦 Found ${cartSnapshot.docs.length} cart items');

      final items = <CartItem>[];
      for (var doc in cartSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>? ?? {};
        
        // DEBUG: Print cart item data
        print('🛒 Cart Item: ${data['name']}, Qty: ${data['quantity']}');
        
        items.add(CartItem(
          id: doc.id,
          productId: data['productId'] as String? ?? '',
          name: data['name'] as String? ?? 'Unknown Product',
          description: data['description'] as String? ?? '',
          price: (data['price'] as num? ?? 0).toDouble(),
          imageUrl: data['imageUrl'] as String? ?? '',
          quantity: data['quantity'] as int? ?? 1,
          addedAt: (data['addedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          storeId: data['storeId'] as String? ?? '',
          storeName: data['storeName'] as String? ?? 'Unknown Store',
          isInStock: data['isInStock'] as bool? ?? true,
          category: data['category'] as String? ?? '',
          sellerName: data['sellerName'] as String? ?? '',
          sellerId: data['sellerId'] as String? ?? '',
          userName: data['userName'] as String? ?? '',
          userEmail: data['userEmail'] as String? ?? '',
        ));
      }

      print('✅ Loaded ${items.length} cart items');
      
      setState(() {
        _cartItems = items;
        _calculateTotal();
        _isLoading = false;
      });
      
      // Print loaded items for debugging
      for (var item in items) {
        print('📋 Loaded: ${item.name} x${item.quantity}');
      }
      
    } catch (e) {
      print('❌ Error loading cart items: $e');
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load cart items: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _calculateTotal() {
    double subtotal = 0.0;
    for (var item in _cartItems) {
      subtotal += item.price * item.quantity;
    }
    
    print('💰 Subtotal: $subtotal');
    
    setState(() {
      _subtotal = subtotal;
    });
  }

  Future<void> _updateQuantity(String itemId, int newQuantity) async {
    if (newQuantity < 1) {
      await _removeFromCart(itemId);
      return;
    }

    try {
      await _firestore.collection('cart').doc(itemId).update({
        'quantity': newQuantity,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        final index = _cartItems.indexWhere((item) => item.id == itemId);
        if (index != -1) {
          _cartItems[index] = _cartItems[index].copyWith(quantity: newQuantity);
          _calculateTotal();
          print('📈 Updated quantity: ${_cartItems[index].name} x$newQuantity');
        }
      });
      
      widget.onCartUpdated();
    } catch (e) {
      print('❌ Error updating quantity: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update quantity: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _removeFromCart(String itemId) async {
    try {
      final item = _cartItems.firstWhere((item) => item.id == itemId);
      print('🗑️ Removing item: ${item.name}');
      
      await _firestore.collection('cart').doc(itemId).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _cartItems.removeWhere((item) => item.id == itemId);
        _calculateTotal();
      });

      widget.onCartUpdated();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item removed from cart'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      print('❌ Error removing item: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to remove item: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _clearCart() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final batch = _firestore.batch();
      final cartItems = await _firestore
          .collection('cart')
          .where('userId', isEqualTo: user.uid)
          .where('isActive', isEqualTo: true)
          .get();

      for (var doc in cartItems.docs) {
        batch.update(doc.reference, {
          'isActive': false,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      setState(() {
        _cartItems.clear();
        _calculateTotal();
      });

      widget.onCartUpdated();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cart cleared successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('❌ Error clearing cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to clear cart: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  double get _tax => _subtotal * _taxRate;
  double get _total => _subtotal + _shippingFee + _tax;

  Widget _buildCartItemCard(CartItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              image: item.imageUrl.isNotEmpty 
                  ? DecorationImage(
                      image: NetworkImage(item.imageUrl),
                      fit: BoxFit.cover,
                    )
                  : DecorationImage(
                      image: NetworkImage('https://via.placeholder.com/100x100'),
                      fit: BoxFit.cover,
                    ),
            ),
            child: item.imageUrl.isEmpty
                ? const Center(
                    child: Icon(
                      Icons.shopping_bag,
                      size: 40,
                      color: Colors.grey,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          
          // Product Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Name and Price
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF212529),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '₱${(item.price * item.quantity).toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A5D1A),
                      ),
                    ),
                  ],
                ),
                
                // Store Name
                if (item.storeName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.store_outlined, size: 14, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          item.storeName,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6C757D),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                
                // Category
                if (item.category.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                
                // Stock Status
                if (!item.isInStock)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.warning, size: 12, color: Colors.red),
                          const SizedBox(width: 4),
                          Text(
                            'Out of Stock',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.red[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                
                // User info (for debugging)
                if (item.userName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.person_outline, size: 12, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          'Added by: ${item.userName}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                
                // Quantity Controls
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₱${item.price.toStringAsFixed(2)} each',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF6C757D),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color.fromARGB(255, 84, 77, 77)),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => _updateQuantity(item.id, item.quantity - 1),
                              icon: const Icon(Icons.remove, size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 24),
                            ),
                            Container(
                              width: 30,
                              alignment: Alignment.center,
                              child: Text(
                                item.quantity.toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => _updateQuantity(item.id, item.quantity + 1),
                              icon: const Icon(Icons.add, size: 16),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 24),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Remove Button
          IconButton(
            onPressed: () => _removeFromCart(item.id),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Remove item',
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF212529),
            ),
          ),
          const SizedBox(height: 20),
          
          _buildSummaryRow('Subtotal', '₱${_subtotal.toStringAsFixed(2)}'),
          _buildSummaryRow('Shipping Fee', '₱${_shippingFee.toStringAsFixed(2)}'),
          _buildSummaryRow('Tax (${(_taxRate * 100).toStringAsFixed(0)}%)', '₱${_tax.toStringAsFixed(2)}'),
          
          const Divider(height: 30),
          
          _buildSummaryRow(
            'Total',
            '₱${_total.toStringAsFixed(2)}',
            isTotal: true,
          ),
          
          const SizedBox(height: 24),
          
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _cartItems.isEmpty ? null : () => _checkout(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A5D1A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Proceed to Checkout',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          
          if (_cartItems.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                'Add items to your cart to checkout',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFF6C757D),
              fontWeight: isTotal ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 20 : 14,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w600,
              color: isTotal ? const Color(0xFF1A5D1A) : const Color(0xFF212529),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkout(BuildContext context) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('Please login to checkout');
      }

      if (_cartItems.isEmpty) {
        throw Exception('Your cart is empty');
      }

      // Check stock availability
      for (var item in _cartItems) {
        if (!item.isInStock) {
          throw Exception('${item.name} is out of stock');
        }
      }

      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          title: Text('Processing Order'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Please wait while we process your order...'),
            ],
          ),
        ),
      );

      // Create order
      final orderId = DateTime.now().millisecondsSinceEpoch.toString();
      final orderData = {
        'orderId': orderId,
        'userId': user.uid,
        'userEmail': user.email,
        'userName': _cartItems.first.userName,
        'items': _cartItems.map((item) => {
          'productId': item.productId,
          'name': item.name,
          'price': item.price,
          'quantity': item.quantity,
          'imageUrl': item.imageUrl,
          'storeId': item.storeId,
          'storeName': item.storeName,
          'sellerId': item.sellerId,
          'sellerName': item.sellerName,
          'category': item.category,
        }).toList(),
        'subtotal': _subtotal,
        'shippingFee': _shippingFee,
        'tax': _tax,
        'total': _total,
        'status': 'pending',
        'paymentStatus': 'pending',
        'shippingStatus': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'customerName': user.displayName ?? _cartItems.first.userName,
        'customerEmail': user.email ?? _cartItems.first.userEmail,
        'customerPhone': user.phoneNumber ?? '',
      };

      // Save order to Firestore
      await _firestore.collection('orders').doc(orderId).set(orderData);
      print('✅ Order created: $orderId');
      
      // Close loading dialog
      if (context.mounted) {
        Navigator.pop(context);
      }

      // Clear cart
      await _clearCart();
      
      // Show success dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('🎉 Order Placed!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your order has been placed successfully!'),
              const SizedBox(height: 16),
              Text(
                'Order #$orderId',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 8),
              const Text('You will receive an email confirmation shortly.'),
              const SizedBox(height: 16),
              Text(
                'Total: ₱${_total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context); // Go back to previous screen
              },
              child: const Text('Continue Shopping'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
                // TODO: Navigate to orders page
                // Navigator.push(context, MaterialPageRoute(
                //   builder: (context) => OrdersPage(),
                // ));
              },
              child: const Text('View Orders'),
            ),
          ],
        ),
      );
    } catch (e) {
      print('❌ Checkout error: $e');
      
      // Close loading dialog if it's still open
      if (context.mounted) {
        Navigator.pop(context);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Checkout failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'My Cart',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        actions: [
          if (_cartItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _clearCart,
              tooltip: 'Clear Cart',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCartItems,
            tooltip: 'Refresh Cart',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Loading your cart...',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: _isWeb ? 40 : 20,
                vertical: 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Shopping Cart',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF212529),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_cartItems.length} ${_cartItems.length == 1 ? 'item' : 'items'}',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Color(0xFF6C757D),
                            ),
                          ),
                        ],
                      ),
                      if (_cartItems.isNotEmpty)
                        TextButton.icon(
                          onPressed: _clearCart,
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          label: const Text(
                            'Clear All',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  if (_cartItems.isEmpty)
                    _buildEmptyCart()
                  else
                    _isWeb
                        ? _buildWebLayout()
                        : _buildMobileLayout(),
                ],
              ),
            ),
    );
  }

  Widget _buildWebLayout() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Cart Items List
        Expanded(
          flex: 2,
          child: Column(
            children: [
              ..._cartItems.map((item) => _buildCartItemCard(item)),
            ],
          ),
        ),
        
        const SizedBox(width: 32),
        
        // Order Summary
        Container(
          width: 400,
          child: _buildOrderSummary(),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        // Cart Items List
        Column(
          children: [
            ..._cartItems.map((item) => _buildCartItemCard(item)),
          ],
        ),
        
        const SizedBox(height: 32),
        
        // Order Summary
        _buildOrderSummary(),
      ],
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 100),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 60,
                color: Color(0xFF6C757D),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Your cart is empty',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Color(0xFF212529),
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Add some products to your cart and they will appear here.',
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF6C757D),
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () {
                // Go back to products page
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A5D1A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Browse Products'),
            ),
          ],
        ),
      ),
    );
  }
}

// Helper class for cart items with additional user info
class CartItem {
  final String id;
  final String productId;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final int quantity;
  final DateTime addedAt;
  final String storeId;
  final String storeName;
  final bool isInStock;
  final String category;
  final String sellerName;
  final String sellerId;
  final String userName;
  final String userEmail;

  CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.quantity,
    required this.addedAt,
    required this.storeId,
    required this.storeName,
    required this.isInStock,
    required this.category,
    required this.sellerName,
    required this.sellerId,
    required this.userName,
    required this.userEmail,
  });

  CartItem copyWith({
    String? id,
    String? productId,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    int? quantity,
    DateTime? addedAt,
    String? storeId,
    String? storeName,
    bool? isInStock,
    String? category,
    String? sellerName,
    String? sellerId,
    String? userName,
    String? userEmail,
  }) {
    return CartItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      quantity: quantity ?? this.quantity,
      addedAt: addedAt ?? this.addedAt,
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      isInStock: isInStock ?? this.isInStock,
      category: category ?? this.category,
      sellerName: sellerName ?? this.sellerName,
      sellerId: sellerId ?? this.sellerId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
    );
  }
}