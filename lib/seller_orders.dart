import 'package:catbalogan_online_market/seller_models.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required String sellerId, required StoreInfo storeInfo});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  List<UserOrder> _allOrders = [];
  List<UserOrder> get _activeOrders => _allOrders.where((order) => 
      order.status != 'completed' && 
      order.status != 'cancelled' && 
      order.status != 'delivered').toList();
  
  List<UserOrder> get _orderHistory => _allOrders.where((order) => 
      order.status == 'completed' || 
      order.status == 'cancelled' || 
      order.status == 'delivered').toList();
  
  String _selectedTab = 'active';
  bool _isLoading = true;
  bool _isWeb = false;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = _auth.currentUser?.uid;
    _loadOrders();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mediaQuery = MediaQuery.of(context);
    _isWeb = mediaQuery.size.width >= 768;
  }

  Future<void> _loadOrders() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final ordersQuery = await _firestore
          .collection('orders')
          .get();

      final orders = <UserOrder>[];
      
      for (var doc in ordersQuery.docs) {
        try {
          final data = doc.data();
          
          final shippingAddressData = data['shippingAddress'] as Map<String, dynamic>? ?? {};
          final shippingAddress = ShippingAddress(
            fullName: shippingAddressData['fullName'] as String? ?? 'Not specified',
            phone: shippingAddressData['phone'] as String? ?? 'Not specified',
            barangay: shippingAddressData['barangay'] as String? ?? 'Not specified',
            street: shippingAddressData['street'] as String? ?? 'Not specified',
            houseNumber: shippingAddressData['houseNumber'] as String? ?? '',
            landmark: shippingAddressData['landmark'] as String? ?? '',
            addressType: shippingAddressData['addressType'] as String? ?? 'Home',
            isDefault: shippingAddressData['isDefault'] as bool? ?? false,
          );

          final paymentMethodData = data['paymentMethod'] as Map<String, dynamic>? ?? {};
          final paymentMethod = paymentMethodData['name'] as String? ?? 'Cash on Delivery';

          final itemsData = data['items'] as List<dynamic>? ?? [];
          final items = itemsData.map((item) {
            if (item is Map<String, dynamic>) {
              return item;
            }
            return <String, dynamic>{};
          }).toList();

          Timestamp? createdAtTimestamp = data['createdAt'] as Timestamp?;
          Timestamp? orderDateTimestamp = data['orderDate'] as Timestamp?;
          Timestamp? updatedAtTimestamp = data['updatedAt'] as Timestamp?;
          Timestamp? deliveryDateTimestamp = data['deliveryDate'] as Timestamp?;

          final order = UserOrder(
            id: doc.id,
            orderId: data['orderId'] as String? ?? 'N/A',
            parentOrderId: data['parentOrderId'] as String? ?? '',
            userId: data['userId'] as String? ?? '',
            userName: data['userName'] as String? ?? 'Customer',
            userEmail: data['userEmail'] as String? ?? '',
            sellerId: data['sellerId'] as String? ?? '',
            sellerName: data['sellerName'] as String? ?? 'Unknown Seller',
            storeId: data['storeId'] as String? ?? '',
            storeName: data['storeName'] as String? ?? 'Unknown Store',
            items: items,
            subtotal: (data['subtotal'] as num? ?? 0).toDouble(),
            shippingFee: (data['shippingFee'] as num? ?? 0).toDouble(),
            tax: (data['tax'] as num? ?? 0).toDouble(),
            total: (data['total'] as num? ?? 0).toDouble(),
            status: data['status'] as String? ?? 'pending',
            paymentMethod: paymentMethod,
            paymentStatus: data['paymentStatus'] as String? ?? 'pending',
            shippingAddress: shippingAddress,
            customerNotes: data['customerNotes'] as String? ?? '',
            customerPhone: data['customerPhone'] as String? ?? shippingAddress.phone,
            orderDate: orderDateTimestamp?.toDate() ?? createdAtTimestamp?.toDate() ?? DateTime.now(),
            createdAt: createdAtTimestamp?.toDate() ?? DateTime.now(),
            updatedAt: updatedAtTimestamp?.toDate() ?? DateTime.now(),
            deliveryDate: deliveryDateTimestamp?.toDate(),
          );

          orders.add(order);
        } catch (e) {
          print('Error parsing order: $e');
        }
      }

      orders.sort((a, b) => b.orderDate.compareTo(a.orderDate));
      
      setState(() {
        _allOrders = orders;
        _isLoading = false;
      });
      
    } catch (e) {
      print('Error loading orders: $e');
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Failed to load orders', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(e.toString(), style: const TextStyle(fontSize: 12)),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  List<UserOrder> get _displayedOrders {
    return _selectedTab == 'active' ? _activeOrders : _orderHistory;
  }

  Widget _buildOrderCard(UserOrder order) {
    final statusColor = _getOrderStatusColor(order.status);
    final statusText = _getOrderStatusText(order.status);
    final isActive = !['completed', 'cancelled', 'delivered'].contains(order.status);
    final isCurrentUserOrder = order.userId == _currentUserId;
    final isSellerForThisOrder = order.sellerId == _currentUserId;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isCurrentUserOrder ? Colors.green.withOpacity(0.3) : Colors.grey.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with order info and status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A5D1A),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'ORDER #${order.orderId}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            if (isCurrentUserOrder)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.green),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.person, size: 12, color: Colors.green),
                                    SizedBox(width: 4),
                                    Text(
                                      'Your Order',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          DateFormat('MMM dd, yyyy • hh:mm a').format(order.orderDate),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                        if (!isCurrentUserOrder)
                          Container(
                            margin: const EdgeInsets.only(top: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blueGrey[50],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Customer: ${order.userName}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.blueGrey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: statusColor.withOpacity(0.3), width: 1),
                        ),
                        child: Text(
                          statusText.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '₱${order.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A5D1A),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Store Info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A5D1A).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.storefront,
                        color: Color(0xFF1A5D1A),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.storeName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Seller: ${order.sellerName}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Items Summary
              Row(
                children: [
                  Icon(Icons.shopping_bag, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 8),
                  Text(
                    '${order.items.length} ${order.items.length == 1 ? 'Item' : 'Items'}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[700],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getPaymentMethodColor(order.paymentMethod),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      order.paymentMethod.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
              
              // Action Buttons
              Row(
                children: [
                  // View Details Button
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showOrderDetails(order),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        side: BorderSide(color: Colors.grey[300]!),
                      ),
                      icon: const Icon(Icons.remove_red_eye_outlined, size: 18),
                      label: const Text(
                        'View Details',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  
                  const SizedBox(width: 12),
                  
                  // Conditional Buttons
                  if (isActive && isCurrentUserOrder)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _cancelOrder(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  
                  if (isActive && isSellerForThisOrder && order.status == 'pending')
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _showApproveOrderDialog(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text(
                          'Approve',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  
                  if (isActive && isSellerForThisOrder && order.status != 'pending')
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _updateOrderStatus(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                        icon: const Icon(Icons.update, size: 18),
                        label: const Text(
                          'Update',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  
                  if (!isActive && isCurrentUserOrder)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _rateOrder(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue[600],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 2,
                        ),
                        icon: const Icon(Icons.star_outline, size: 18),
                        label: const Text(
                          'Rate',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  
                  if (!isCurrentUserOrder && !isSellerForThisOrder && !isActive)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Text(
                            'View Only',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderDetailsSheet(UserOrder order) {
    final isCurrentUserOrder = order.userId == _currentUserId;
    final isSellerForThisOrder = order.sellerId == _currentUserId;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with close button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Details',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A5D1A),
                    ),
                  ),
                  Text(
                    'ID: ${order.orderId}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.close, size: 20),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Status Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getOrderStatusColor(order.status).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _getOrderStatusColor(order.status).withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Order Status',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getOrderStatusText(order.status).toUpperCase(),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _getOrderStatusColor(order.status),
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Payment',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.paymentStatus.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: order.paymentStatus == 'paid' ? Colors.green : Colors.orange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Order Information Section
          const Text(
            'Order Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A5D1A),
            ),
          ),
          const SizedBox(height: 12),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildDetailRow('Order Date', DateFormat('MMM dd, yyyy • hh:mm a').format(order.orderDate)),
                _buildDetailRow('Store', order.storeName),
                _buildDetailRow('Seller', order.sellerName),
                if (!isCurrentUserOrder) _buildDetailRow('Customer', order.userName),
                if (order.deliveryDate != null) _buildDetailRow('Delivery Date', DateFormat('MMM dd, yyyy • hh:mm a').format(order.deliveryDate!)),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Shipping Address Section
          const Text(
            'Delivery Address',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A5D1A),
            ),
          ),
          const SizedBox(height: 12),
          
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.shippingAddress.fullName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  order.shippingAddress.phone,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${order.shippingAddress.houseNumber} ${order.shippingAddress.street}',
                  style: const TextStyle(fontSize: 14),
                ),
                Text(
                  '${order.shippingAddress.barangay}, Catbalogan City',
                  style: const TextStyle(fontSize: 14),
                ),
                if (order.shippingAddress.landmark.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '📍 Landmark: ${order.shippingAddress.landmark}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Order Items Section
          const Text(
            'Order Items',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A5D1A),
            ),
          ),
          const SizedBox(height: 12),
          
          ...order.items.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item['imageUrl'] != null && item['imageUrl'].toString().isNotEmpty)
                    Container(
                      width: 70,
                      height: 70,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: DecorationImage(
                          image: NetworkImage(item['imageUrl'].toString()),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['name']?.toString() ?? 'Product',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Quantity: ${item['quantity'] ?? 1} × ₱${(item['price'] as num? ?? 0).toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '₱${((item['price'] as num? ?? 0) * (item['quantity'] as num? ?? 1)).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A5D1A),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          
          const SizedBox(height: 24),
          
          // Order Summary Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF1A5D1A).withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1A5D1A).withOpacity(0.1)),
            ),
            child: Column(
              children: [
                _buildSummaryRow('Subtotal', '₱${order.subtotal.toStringAsFixed(2)}'),
                _buildSummaryRow('Shipping Fee', '₱${order.shippingFee.toStringAsFixed(2)}'),
                _buildSummaryRow('Tax', '₱${order.tax.toStringAsFixed(2)}'),
                const Divider(height: 24),
                _buildSummaryRow(
                  'Total Amount',
                  '₱${order.total.toStringAsFixed(2)}',
                  isTotal: true,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 30),
          
          // Action Buttons (Only for relevant users)
          if (isCurrentUserOrder || isSellerForThisOrder)
            Column(
              children: [
                if (isCurrentUserOrder && order.status == 'pending')
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton.icon(
                      onPressed: () => _cancelOrder(order),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[600],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      icon: const Icon(Icons.cancel),
                      label: const Text(
                        'Cancel Order',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                
                if (isSellerForThisOrder && order.status == 'pending')
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton.icon(
                      onPressed: () => _showApproveOrderDialog(order),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green[600],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      icon: const Icon(Icons.check_circle),
                      label: const Text(
                        'Approve Order',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                
                if (isSellerForThisOrder && order.status != 'pending' && order.status != 'cancelled')
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ElevatedButton.icon(
                      onPressed: () => _updateOrderStatus(order),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[600],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      icon: const Icon(Icons.update),
                      label: const Text(
                        'Update Status',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                
                if (isCurrentUserOrder && (order.status == 'completed' || order.status == 'delivered'))
                  ElevatedButton.icon(
                    onPressed: () => _rateOrder(order),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange[600],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    icon: const Icon(Icons.star),
                    label: const Text(
                      'Rate & Review',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.w600 : FontWeight.normal,
              color: isTotal ? Colors.black : Colors.grey[600],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isTotal ? 20 : 16,
              fontWeight: FontWeight.w700,
              color: isTotal ? const Color(0xFF1A5D1A) : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'All Orders',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A5D1A),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Color(0xFF1A5D1A)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF1A5D1A)),
            onPressed: _loadOrders,
            tooltip: 'Refresh',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                // Stats Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCard('Total', _allOrders.length.toString(), Icons.receipt_long),
                    _buildStatCard('Active', _activeOrders.length.toString(), Icons.access_time_filled),
                    _buildStatCard('Revenue', '₱${_orderHistory.fold(0.0, (sum, order) => sum + order.total).toStringAsFixed(2)}', Icons.attach_money),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF1A5D1A),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadOrders,
              color: const Color(0xFF1A5D1A),
              child: Column(
                children: [
                  // Tab Bar
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildTab('Active Orders', 'active', Icons.access_time_filled),
                        ),
                        Expanded(
                          child: _buildTab('Order History', 'history', Icons.history),
                        ),
                      ],
                    ),
                  ),
                  
                  // Orders List
                  Expanded(
                    child: _displayedOrders.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _selectedTab == 'active'
                                      ? Icons.shopping_bag_outlined
                                      : Icons.history_toggle_off_outlined,
                                  size: 80,
                                  color: Colors.grey[300],
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  _selectedTab == 'active'
                                      ? 'No Active Orders'
                                      : 'No Order History',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _selectedTab == 'active'
                                      ? 'No orders are currently active'
                                      : 'No completed or cancelled orders yet',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _displayedOrders.length,
                            itemBuilder: (context, index) {
                              final order = _displayedOrders[index];
                              return _buildOrderCard(order);
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF1A5D1A).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF1A5D1A),
            size: 20,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildTab(String title, String value, IconData icon) {
    final isSelected = _selectedTab == value;
    return InkWell(
      onTap: () => setState(() => _selectedTab = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? const Color(0xFF1A5D1A) : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? const Color(0xFF1A5D1A) : Colors.grey[500],
              ),
              const SizedBox(width: 8),
              Text(
                '$title (${value == 'active' ? _activeOrders.length : _orderHistory.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? const Color(0xFF1A5D1A) : Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showOrderDetails(UserOrder order) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => _buildOrderDetailsSheet(order),
    );
  }

  Color _getOrderStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'processing':
      case 'approved':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getPaymentMethodColor(String method) {
    switch (method.toLowerCase()) {
      case 'cash on delivery':
        return Colors.green;
      case 'credit card':
        return Colors.blue;
      case 'gcash':
        return Colors.purple;
      case 'paypal':
        return Colors.blue[800]!;
      default:
        return const Color(0xFF1A5D1A);
    }
  }

  String _getOrderStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending';
      case 'processing':
        return 'Processing';
      case 'approved':
        return 'Approved';
      case 'shipped':
        return 'Shipped';
      case 'delivered':
      case 'completed':
        return 'Delivered';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Future<void> _cancelOrder(UserOrder order) async {
    if (_currentUserId == null || order.userId != _currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only cancel your own orders'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Order'),
        content: const Text('Are you sure you want to cancel this order? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _firestore.collection('orders').doc(order.id).update({
        'status': 'cancelled',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      await _loadOrders();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order cancelled successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to cancel order: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showApproveOrderDialog(UserOrder order) async {
    if (_currentUserId == null || order.sellerId != _currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only approve orders for your store'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = TimeOfDay.now();

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Approve Order'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Set Delivery Date & Time',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A5D1A),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Delivery Date
                    ListTile(
                      leading: const Icon(Icons.calendar_today, color: Color(0xFF1A5D1A)),
                      title: const Text('Delivery Date'),
                      subtitle: Text(DateFormat('MMMM dd, yyyy').format(selectedDate)),
                      onTap: () async {
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null && picked != selectedDate) {
                          setState(() => selectedDate = picked);
                        }
                      },
                    ),
                    
                    // Delivery Time
                    ListTile(
                      leading: const Icon(Icons.access_time, color: Color(0xFF1A5D1A)),
                      title: const Text('Delivery Time'),
                      subtitle: Text(selectedTime.format(context)),
                      onTap: () async {
                        final TimeOfDay? picked = await showTimePicker(
                          context: context,
                          initialTime: selectedTime,
                        );
                        if (picked != null && picked != selectedTime) {
                          setState(() => selectedTime = picked);
                        }
                      },
                    ),
                    
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    
                    const Text(
                      'Order Items to be Approved:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    ...order.items.take(3).map((item) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: item['imageUrl'] != null && item['imageUrl'].toString().isNotEmpty
                            ? Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  image: DecorationImage(
                                    image: NetworkImage(item['imageUrl'].toString()),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              )
                            : const Icon(Icons.shopping_bag, size: 24),
                        title: Text(
                          item['name']?.toString() ?? 'Product',
                          style: const TextStyle(fontSize: 14),
                        ),
                        subtitle: Text(
                          'Quantity: ${item['quantity'] ?? 1}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    }).toList(),
                    
                    if (order.items.length > 3)
                      Text(
                        '+ ${order.items.length - 3} more items',
                        style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final deliveryDateTime = DateTime(
                      selectedDate.year,
                      selectedDate.month,
                      selectedDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );
                    _approveOrder(order, deliveryDateTime);
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A5D1A),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Approve Order'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _approveOrder(UserOrder order, DateTime deliveryDateTime) async {
    try {
      // Update order status and set delivery date
      await _firestore.collection('orders').doc(order.id).update({
        'status': 'approved',
        'deliveryDate': deliveryDateTime,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Save approved products to Firestore
      for (var item in order.items) {
        final approvedProductData = {
          'orderId': order.orderId,
          'userId': order.userId,
          'userName': order.userName,
          'sellerId': order.sellerId,
          'sellerName': order.sellerName,
          'storeId': order.storeId,
          'storeName': order.storeName,
          'productId': item['productId'] ?? '',
          'productName': item['name'] ?? 'Product',
          'price': item['price'] ?? 0,
          'quantity': item['quantity'] ?? 1,
          'imageUrl': item['imageUrl'] ?? '',
          'category': item['category'] ?? '',
          'deliveryDate': deliveryDateTime,
          'approvedAt': FieldValue.serverTimestamp(),
          'status': 'approved',
          'shippingAddress': {
            'fullName': order.shippingAddress.fullName,
            'phone': order.shippingAddress.phone,
            'barangay': order.shippingAddress.barangay,
            'street': order.shippingAddress.street,
            'houseNumber': order.shippingAddress.houseNumber,
            'landmark': order.shippingAddress.landmark,
          },
          'paymentMethod': order.paymentMethod,
          'total': order.total,
        };

        // Save to approved_products collection
        await _firestore.collection('approved_products').add(approvedProductData);

        // Also update product stock if needed
        if (item['productId'] != null && item['productId'].toString().isNotEmpty) {
          try {
            // Try to find the product in all_products collection
            final productQuery = await _firestore
                .collection('all_products')
                .where('productId', isEqualTo: item['productId'])
                .get();

            if (productQuery.docs.isNotEmpty) {
              final productDoc = productQuery.docs.first;
              final currentStock = productDoc.data()['stock'] as int? ?? 0;
              final orderedQuantity = item['quantity'] as int? ?? 0;
              
              if (currentStock >= orderedQuantity) {
                await productDoc.reference.update({
                  'stock': currentStock - orderedQuantity,
                  'updatedAt': FieldValue.serverTimestamp(),
                });
              }
            }
          } catch (e) {
            print('Error updating product stock: $e');
          }
        }
      }

      await _loadOrders();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Order Approved Successfully!',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Delivery scheduled for: ${DateFormat('MMM dd, yyyy • hh:mm a').format(deliveryDateTime)}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      print('Error approving order: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to approve order: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateOrderStatus(UserOrder order) async {
    if (_currentUserId == null || order.sellerId != _currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only update orders for your store'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final newStatus = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Order Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildStatusOption('Processing', Colors.blue),
            _buildStatusOption('Shipped', Colors.purple),
            _buildStatusOption('Delivered', Colors.green),
            _buildStatusOption('Completed', Colors.green),
          ],
        ),
      ),
    );

    if (newStatus == null) return;

    try {
      await _firestore.collection('orders').doc(order.id).update({
        'status': newStatus.toLowerCase(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (newStatus.toLowerCase() == 'delivered' || newStatus.toLowerCase() == 'completed')
          'deliveryDate': FieldValue.serverTimestamp(),
      });
      
      await _loadOrders();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order status updated to $newStatus'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update order: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildStatusOption(String status, Color color) {
    return ListTile(
      leading: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
      title: Text(status),
      onTap: () => Navigator.pop(context, status),
    );
  }

  Future<void> _rateOrder(UserOrder order) async {
    if (_currentUserId == null || order.userId != _currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You can only rate your own orders'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Rate Your Order'),
          content: const Text('Rating functionality coming soon!'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }
}

class UserOrder {
  final String id;
  final String orderId;
  final String parentOrderId;
  final String userId;
  final String userName;
  final String userEmail;
  final String sellerId;
  final String sellerName;
  final String storeId;
  final String storeName;
  final List<Map<String, dynamic>> items;
  final double subtotal;
  final double shippingFee;
  final double tax;
  final double total;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final ShippingAddress shippingAddress;
  final String customerNotes;
  final String customerPhone;
  final DateTime orderDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deliveryDate;

  UserOrder({
    required this.id,
    required this.orderId,
    required this.parentOrderId,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.sellerId,
    required this.sellerName,
    required this.storeId,
    required this.storeName,
    required this.items,
    required this.subtotal,
    required this.shippingFee,
    required this.tax,
    required this.total,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.shippingAddress,
    required this.customerNotes,
    required this.customerPhone,
    required this.orderDate,
    required this.createdAt,
    required this.updatedAt,
    this.deliveryDate,
  });
}

class ShippingAddress {
  final String fullName;
  final String phone;
  final String barangay;
  final String street;
  final String houseNumber;
  final String landmark;
  final String addressType;
  final bool isDefault;

  ShippingAddress({
    required this.fullName,
    required this.phone,
    required this.barangay,
    required this.street,
    required this.houseNumber,
    required this.landmark,
    required this.addressType,
    required this.isDefault,
  });

  factory ShippingAddress.empty() {
    return ShippingAddress(
      fullName: '',
      phone: '',
      barangay: '',
      street: '',
      houseNumber: '',
      landmark: '',
      addressType: 'Home',
      isDefault: false,
    );
  }
}