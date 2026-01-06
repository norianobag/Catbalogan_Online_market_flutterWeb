// ignore_for_file: avoid_types_as_parameter_names

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'seller_models.dart';

class SellerInventory extends StatefulWidget {
  final String sellerId;
  final StoreInfo storeInfo;

  const SellerInventory({
    super.key,
    required this.sellerId,
    required this.storeInfo,
  });

  @override
  State<SellerInventory> createState() => _SellerInventoryState();
}

class _SellerInventoryState extends State<SellerInventory> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<SellerProduct> _products = [];
  List<SellerProduct> _lowStockProducts = [];
  List<SellerProduct> _outOfStockProducts = [];
  
  bool _isLoading = true;
  
  // Inventory stats
  int _totalProducts = 0;
  int _inStockCount = 0;
  int _lowStockCount = 0;
  int _outOfStockCount = 0;
  double _totalInventoryValue = 0.0;

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    try {
      final productsQuery = await _firestore
          .collection('products')
          .where('sellerId', isEqualTo: widget.sellerId)
          .get();

      final products = productsQuery.docs
          .map((doc) => SellerProduct.fromFirestore(doc))
          .toList();

      // Calculate inventory stats
      _totalProducts = products.length;
      _inStockCount = products.where((p) => p.stock > 10).length;
      _lowStockCount = products.where((p) => p.stock <= 10 && p.stock > 0).length;
      _outOfStockCount = products.where((p) => p.stock == 0).length;
      _totalInventoryValue = products.fold(0.0, (sum, product) {
        return sum + (product.price * product.stock);
      });

      // Filter low stock and out of stock products
      _lowStockProducts = products.where((p) => p.stock <= 10 && p.stock > 0).toList();
      _outOfStockProducts = products.where((p) => p.stock == 0).toList();

      setState(() {
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading inventory: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStock(String productId, int newStock) async {
    try {
      await _firestore.collection('products').doc(productId).update({
        'stock': newStock,
        'isInStock': newStock > 0,
        'updatedAt': Timestamp.now(),
      });

      _loadInventory();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating stock: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _restockProduct(SellerProduct product) async {
    final stockController = TextEditingController(text: product.stock.toString());

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Restock ${product.name}'),
        content: TextField(
          controller: stockController,
          decoration: const InputDecoration(
            labelText: 'New Stock Quantity',
            border: OutlineInputBorder(),
          ),
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newStock = int.tryParse(stockController.text) ?? 0;
              if (newStock >= 0) {
                _updateStock(product.id, newStock);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a valid stock quantity'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Update Stock'),
          ),
        ],
      ),
    );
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
            'Inventory Management',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: SellerAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Track and manage your product inventory',
            style: TextStyle(
              fontSize: 16,
              color: SellerAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Low Stock Alert
          if (_lowStockCount > 0 || _outOfStockCount > 0)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: SellerAppColors.warningColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: SellerAppColors.warningColor),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber,
                    color: SellerAppColors.warningColor,
                    size: 32,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Inventory Alerts',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: SellerAppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_lowStockCount} products have low stock • ${_outOfStockCount} products are out of stock',
                          style: TextStyle(
                            fontSize: 14,
                            color: SellerAppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      // Scroll to low stock products
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SellerAppColors.warningColor,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('View Items'),
                  ),
                ],
              ),
            ),
          
          const SizedBox(height: 32),
          
          // Inventory Summary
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
                  'Inventory Summary',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: SellerAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _buildInventoryStat(
                      'Total Products',
                      '$_totalProducts',
                      Icons.inventory,
                      SellerAppColors.primaryColor,
                    ),
                    _buildInventoryStat(
                      'In Stock',
                      '$_inStockCount',
                      Icons.check_circle,
                      SellerAppColors.successColor,
                    ),
                    _buildInventoryStat(
                      'Low Stock',
                      '$_lowStockCount',
                      Icons.warning,
                      SellerAppColors.warningColor,
                    ),
                    _buildInventoryStat(
                      'Out of Stock',
                      '$_outOfStockCount',
                      Icons.cancel,
                      SellerAppColors.dangerColor,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: SellerAppColors.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Inventory Value',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: SellerAppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '₱${_totalInventoryValue.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 20,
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
          
          // Low Stock Products
          if (_lowStockProducts.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Low Stock Products (≤ 10 units)',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SellerAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: SellerAppColors.borderColor),
                  ),
                  child: Column(
                    children: _lowStockProducts.map((product) {
                      return _buildInventoryItem(product, true);
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          
          // Out of Stock Products
          if (_outOfStockProducts.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Out of Stock Products',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SellerAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: SellerAppColors.borderColor),
                  ),
                  child: Column(
                    children: _outOfStockProducts.map((product) {
                      return _buildInventoryItem(product, false);
                    }).toList(),
                  ),
                ),
              ],
            ),
          
          const SizedBox(height: 32),
          
          // All Products
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'All Products',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: SellerAppColors.textPrimary,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _loadInventory,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: SellerAppColors.borderColor),
                ),
                child: _products.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(40),
                        child: const Center(
                          child: Text(
                            'No products found',
                            style: TextStyle(
                              color: SellerAppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    : Column(
                        children: _products.map((product) {
                          return _buildInventoryItem(product, product.stock <= 10);
                        }).toList(),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryItem(SellerProduct product, bool isLowStock) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: SellerAppColors.borderColor),
        ),
      ),
      child: Row(
        children: [
          // Product Image/Icon
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: SellerAppColors.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: product.imageUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      product.imageUrl,
                      fit: BoxFit.cover,
                    ),
                  )
                : Icon(
                    Icons.shopping_bag,
                    color: SellerAppColors.primaryColor,
                  ),
          ),
          const SizedBox(width: 16),
          
          // Product Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: SellerAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.category,
                  style: TextStyle(
                    fontSize: 14,
                    color: SellerAppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          
          // Stock Info
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${product.stock} units',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _getStockColor(product.stock),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '₱${product.price.toStringAsFixed(2)} each',
                style: TextStyle(
                  fontSize: 14,
                  color: SellerAppColors.textSecondary,
                ),
              ),
            ],
          ),
          
          const SizedBox(width: 16),
          
          // Action Button
          ElevatedButton(
            onPressed: () => _restockProduct(product),
            style: ElevatedButton.styleFrom(
              backgroundColor: isLowStock
                  ? SellerAppColors.warningColor
                  : SellerAppColors.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Restock'),
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryStat(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: SellerAppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
      ),
    );
  }

  Color _getStockColor(int stock) {
    if (stock == 0) {
      return SellerAppColors.dangerColor;
    } else if (stock <= 10) {
      return SellerAppColors.warningColor;
    } else {
      return SellerAppColors.successColor;
    }
  }
}