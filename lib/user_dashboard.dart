import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product.dart' as models;

class DashboardPage extends StatefulWidget {
  final Function(models.Product) onAddToCart;
  final VoidCallback onLogout;
  final String sellerName;

  const DashboardPage({
    super.key,
    required this.onAddToCart,
    required this.onLogout,
    required this.sellerName, required double walletBalance, required Future<void> Function() onWalletUpdate,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<models.Product> _sellerProducts = [];
  List<models.Product> _filteredProducts = [];
  final PageController _carouselController = PageController();
  int _currentCarouselIndex = 0;
  bool _isWeb = false;
  bool _isLoading = true;

  // Carousel images
  final List<Map<String, dynamic>> _carouselItems = [
    {
      'image':
          'https://images.unsplash.com/photo-1556909114-4d0d853e5e28?w=1200&h=600&fit=crop',
      'title': 'Fresh Local Produce',
      'description': 'Direct from Samar farms to your table'
    },
    {
      'image':
          'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=1200&h=600&fit=crop',
      'title': 'Handcrafted Treasures',
      'description': 'Traditional Samar handicrafts'
    },
    {
      'image':
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=1200&h=600&fit=crop',
      'title': 'Authentic Delicacies',
      'description': 'Taste the flavors of Samar'
    },
    {
      'image':
          'https://images.unsplash.com/photo-1599084993091-1cb5c0721cc6?w=1200&h=600&fit=crop',
      'title': 'Fresh Seafood',
      'description': 'From Maqueda Bay to your kitchen'
    },
  ];

  final List<Map<String, dynamic>> _categories = [
    {
      'name': 'Food',
      'icon': Icons.restaurant,
      'color': const Color(0xFFFF6B00),
      'image':
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400&h=300&fit=crop',
    },
    {
      'name': 'Handicrafts',
      'icon': Icons.handyman,
      'color': const Color(0xFF4CAF50),
      'image':
          'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=400&h=300&fit=crop',
    },
    {
      'name': 'Seafood',
      'icon': Icons.set_meal,
      'color': const Color(0xFF2196F3),
      'image':
          'https://images.unsplash.com/photo-1599084993091-1cb5c0721cc6?w=400&h=300&fit=crop',
    },
    {
      'name': 'Groceries',
      'icon': Icons.shopping_basket,
      'color': const Color(0xFF9C27B0),
      'image':
          'https://images.unsplash.com/photo-1615471618986-2045ee0e8e5c?w=400&h=300&fit=crop',
    },
    {
      'name': 'Clothing',
      'icon': Icons.checkroom,
      'color': const Color(0xFFE91E63),
      'image':
          'https://images.unsplash.com/photo-1489987707025-afc232f7ea0f?w=400&h=300&fit=crop',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadSellerProducts();
    
    // Auto-rotate carousel
    _startAutoCarousel();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mediaQuery = MediaQuery.of(context);
    _isWeb = mediaQuery.size.width >= 768;
  }

  @override
  void dispose() {
    _carouselController.dispose();
    super.dispose();
  }

  Future<void> _loadSellerProducts() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      // Load products from the current seller only
      final querySnapshot = await _firestore
          .collection('products')
          .where('sellerName', isEqualTo: widget.sellerName)
          .where('status', isEqualTo: 'active')
          .orderBy('createdAt', descending: true)
          .get();

      _sellerProducts = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return models.Product(
          id: doc.id,
          name: data['name'] ?? '',
          description: data['description'] ?? '',
          price: (data['price'] ?? 0.0).toDouble(),
          imageUrl: data['imageUrl'] ?? '',
          category: data['category'] ?? 'Uncategorized',
          seller: data['sellerName'] ?? widget.sellerName,
          rating: (data['rating'] ?? 0.0).toDouble(),
          location: data['location'] ?? '',
          storeId: data['storeId'] ?? '',
          storeName: data['storeName'] ?? '',
          isInStock: data['isInStock'] ?? false,
          updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
          sellerId: '',
          sellerName: '',
          availableForPickup: null,
          stock: null,
          availableForDelivery: null,
          source: null,
          reviewCount: 0,
          isTrending: false,
          isPromo: false,
          storePhone: null,
          storeType: null,
          storeHours: null, availableForPinullckup: null,
        );
      }).toList();

      setState(() {
        _filteredProducts.addAll(_sellerProducts);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading seller products: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _startAutoCarousel() {
    Future.delayed(const Duration(seconds: 3), () {
      if (_carouselController.hasClients) {
        if (_currentCarouselIndex < _carouselItems.length - 1) {
          _carouselController.nextPage(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        } else {
          _carouselController.animateToPage(
            0,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
        _startAutoCarousel();
      }
    });
  }

  Widget _buildCarouselIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: _carouselItems.asMap().entries.map((entry) {
        return GestureDetector(
          onTap: () => _carouselController.animateToPage(
            entry.key,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          ),
          child: Container(
            width: _currentCarouselIndex == entry.key ? 24.0 : 8.0,
            height: 8.0,
            margin: const EdgeInsets.symmetric(horizontal: 4.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4.0),
              color: _currentCarouselIndex == entry.key
                  ? const Color(0xFF1A5D1A)
                  : Colors.white.withOpacity(0.5),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _handleAddToCart(models.Product product) {
    widget.onAddToCart(product);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} added to cart!'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1A5D1A),
      ),
    );
  }

  Widget _buildProductCard(models.Product product) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 150,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              image: DecorationImage(
                image: NetworkImage(product.imageUrl),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212529),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.store,
                      size: 12,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      product.sellerId,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.star, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${product.rating}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₱${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A5D1A),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _handleAddToCart(product),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A5D1A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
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

  Widget _buildCategoryCard(Map<String, dynamic> category) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: NetworkImage(category['image']),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black.withOpacity(0.3),
            BlendMode.darken,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            // Filter products by category
            if (category['name'] == 'All') {
              setState(() {
                _filteredProducts = List.from(_sellerProducts);
              });
            } else {
              setState(() {
                _filteredProducts = _sellerProducts
                    .where((product) => product.category == category['name'])
                    .toList();
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withOpacity(0.6),
                  Colors.transparent,
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Icon(
                    category['icon'],
                    color: category['color'],
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  category['name'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE9ECEF)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const Spacer(),
                const Icon(Icons.more_vert, color: Color(0xFF6C757D)),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF212529),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: const Color(0xFF6C757D),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A5D1A)),
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          // Welcome Header (NOW AT THE VERY TOP)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: _isWeb ? 40 : 20,
              vertical: 40,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF1A5D1A).withOpacity(0.08),
                  const Color(0xFFF8F9FA),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A5D1A).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF1A5D1A).withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.dashboard, size: 14, color: Color(0xFF1A5D1A)),
                      const SizedBox(width: 6),
                      Text(
                        'DASHBOARD',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A5D1A),
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // Carousel Section
                Container(
                  height: _isWeb ? 400 : 250,
                  margin: const EdgeInsets.only(bottom: 40),
                  child: Stack(
                    children: [
                      // Carousel Images
                      PageView.builder(
                        controller: _carouselController,
                        itemCount: _carouselItems.length,
                        onPageChanged: (index) {
                          setState(() {
                            _currentCarouselIndex = index;
                          });
                        },
                        itemBuilder: (context, index) {
                          return Container(
                            margin: EdgeInsets.symmetric(
                              horizontal: _isWeb ? 40 : 20,
                              vertical: 20,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              image: DecorationImage(
                                image: NetworkImage(
                                  _carouselItems[index]['image'],
                                ),
                                fit: BoxFit.cover,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.black.withOpacity(0.7),
                                    Colors.transparent,
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(_isWeb ? 40 : 20),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _carouselItems[index]['title'],
                                      style: TextStyle(
                                        fontSize: _isWeb ? 32 : 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _carouselItems[index]['description'],
                                      style: TextStyle(
                                        fontSize: _isWeb ? 16 : 14,
                                        color: Colors.white.withOpacity(0.9),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      // Carousel Indicators
                      Positioned(
                        bottom: 40,
                        left: 0,
                        right: 0,
                        child: _buildCarouselIndicator(),
                      ),
                    ],
                  ),
                ),

                // Welcome Text
                Text(
                  'Welcome Back,\n${widget.sellerName}!',
                  style: TextStyle(
                    fontSize: _isWeb ? 48 : 36,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF212529),
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Manage your products and track sales performance.',
                  style: TextStyle(
                    fontSize: 18,
                    color: const Color(0xFF6C757D),
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 40),
                Row(
                  children: [
                    _buildDashboardStatCard('Total Products', '${_sellerProducts.length}', Icons.shopping_bag, const Color(0xFF1A5D1A)),
                    const SizedBox(width: 20),
                    _buildDashboardStatCard('Revenue', '₱${_calculateTotalRevenue()}', Icons.attach_money, const Color(0xFF4CAF50)),
                    const SizedBox(width: 20),
                    _buildDashboardStatCard('Active Orders', '${_getActiveOrdersCount()}', Icons.mail, const Color(0xFF2196F3)),
                    const SizedBox(width: 20),
                    _buildDashboardStatCard('In Stock', '${_getInStockCount()}', Icons.store, const Color(0xFF9C27B0)),
                  ],
                ),
              ],
            ),
          ),

          // Quick Stats Section
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: _isWeb ? 40 : 20,
              vertical: 40,
            ),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Business Overview',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF212529),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your seller performance dashboard',
                  style: TextStyle(
                    fontSize: 16,
                    color: const Color(0xFF6C757D),
                  ),
                ),
                const SizedBox(height: 32),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _isWeb ? 4 : 2,
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 20,
                    childAspectRatio: _isWeb ? 1.5 : 1.2,
                  ),
                  itemCount: 4,
                  itemBuilder: (context, index) {
                    final stats = [
                      {
                        'title': 'Today\'s Sales',
                        'value': '₱${_calculateTodaySales()}',
                        'change': '+12%',
                        'icon': Icons.trending_up,
                        'color': const Color(0xFF1A5D1A),
                      },
                      {
                        'title': 'Total Views',
                        'value': '${_getTotalViews()}',
                        'change': '+5%',
                        'icon': Icons.remove_red_eye,
                        'color': const Color(0xFF2196F3),
                      },
                      {
                        'title': 'Best Seller',
                        'value': _getBestSeller(),
                        'change': '+3%',
                        'icon': Icons.star,
                        'color': const Color(0xFF4CAF50),
                      },
                      {
                        'title': 'Avg. Rating',
                        'value': '${_getAverageRating()}',
                        'change': '+8%',
                        'icon': Icons.thumb_up,
                        'color': const Color(0xFF9C27B0),
                      },
                    ];
                    
                    return Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE9ECEF)),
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
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: stats[index]['color']!.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              stats[index]['icon'] as IconData,
                              color: stats[index]['color'] as Color,
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            stats[index]['title'] as String,
                            style: TextStyle(
                              fontSize: 14,
                              color: const Color(0xFF6C757D),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  stats[index]['value'] as String,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF212529),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1A5D1A).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.trending_up, size: 12, color: Color(0xFF1A5D1A)),
                                    const SizedBox(width: 4),
                                    Text(
                                      stats[index]['change'] as String,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF1A5D1A),
                                        fontWeight: FontWeight.w600,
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
                  },
                ),
              ],
            ),
          ),

          // Categories Section
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: _isWeb ? 40 : 20,
              vertical: 60,
            ),
            color: const Color(0xFFF8F9FA),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Product Categories',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF212529),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Filter your products by category',
                  style: TextStyle(
                    fontSize: 16,
                    color: const Color(0xFF6C757D),
                  ),
                ),
                const SizedBox(height: 40),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _isWeb ? 5 : 3,
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 20,
                    childAspectRatio: 1,
                  ),
                  itemCount: _categories.length + 1, // +1 for "All" category
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildCategoryCard({
                        'name': 'All',
                        'icon': Icons.all_inclusive,
                        'color': const Color(0xFF1A5D1A),
                        'image':
                            'https://images.unsplash.com/photo-1556909114-4d0d853e5e28?w=400&h=300&fit=crop',
                      });
                    }
                    return _buildCategoryCard(_categories[index - 1]);
                  },
                ),
              ],
            ),
          ),

          // Featured Products
          if (_sellerProducts.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: _isWeb ? 40 : 20,
                vertical: 60,
              ),
              color: Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Featured Products',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212529),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Top performing products from your store',
                    style: TextStyle(
                      fontSize: 16,
                      color: const Color(0xFF6C757D),
                    ),
                  ),
                  const SizedBox(height: 40),
                  if (_sellerProducts.length <= (_isWeb ? 4 : 3))
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: _isWeb ? 4 : 2,
                        crossAxisSpacing: 20,
                        mainAxisSpacing: 20,
                        childAspectRatio: 0.75,
                      ),
                      itemCount: _sellerProducts.length,
                      itemBuilder: (context, index) {
                        return _buildProductCard(_sellerProducts[index]);
                      },
                    )
                  else
                    SizedBox(
                      height: _isWeb ? 320 : 280,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: _sellerProducts
                            .take(_isWeb ? 4 : 3)
                            .map((product) => Container(
                                  width: _isWeb ? 280 : 260,
                                  margin: EdgeInsets.only(
                                      right: _isWeb ? 30 : 20),
                                  child: _buildProductCard(product),
                                ))
                            .toList(),
                      ),
                    ),
                ],
              ),
            ),

          // All Products Grid
          if (_filteredProducts.isNotEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: _isWeb ? 40 : 20,
                vertical: 60,
              ),
              color: const Color(0xFFF8F9FA),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'All Your Products',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF212529),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Complete inventory of your products',
                    style: TextStyle(
                      fontSize: 16,
                      color: const Color(0xFF6C757D),
                    ),
                  ),
                  const SizedBox(height: 40),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _isWeb ? 4 : 2,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      return _buildProductCard(_filteredProducts[index]);
                    },
                  ),
                ],
              ),
            ),

          // Empty State
          if (_sellerProducts.isEmpty)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: _isWeb ? 40 : 20,
                vertical: 80,
              ),
              color: Colors.white,
              child: Column(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 100,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'No Products Yet',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF212529),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Start adding products to your store to see them here',
                    style: TextStyle(
                      fontSize: 16,
                      color: const Color(0xFF6C757D),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: _isWeb ? 300 : double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        // Navigate to add product page
                        _navigateToAddProduct();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A5D1A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 4,
                      ),
                      child: const Text(
                        'Add Your First Product',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // CTA Section
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: _isWeb ? 40 : 20,
              vertical: 80,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF1A5D1A),
                  const Color(0xFF2E8B2E),
                ],
              ),
            ),
            child: Column(
              children: [
                Text(
                  'Grow Your Business',
                  style: TextStyle(
                    fontSize: _isWeb ? 32 : 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Text(
                  'Add more products to increase your sales and reach more customers',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white.withOpacity(0.9),
                    height: 1.6,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: _isWeb ? 300 : double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      _navigateToAddProduct();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1A5D1A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 4,
                    ),
                    child: const Text(
                      'Add New Product',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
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

  String _calculateTotalRevenue() {
    // Mock calculation - in real app, this would come from orders
    double total = 0;
    for (var product in _sellerProducts) {
      total += product.price * 10; // Mock sales quantity
    }
    return total.toStringAsFixed(0);
  }

  String _calculateTodaySales() {
    // Mock calculation
    double total = 0;
    for (var product in _sellerProducts) {
      total += product.price * 2; // Mock daily sales
    }
    return total.toStringAsFixed(0);
  }

  String _getActiveOrdersCount() {
    // Mock data - in real app, fetch from orders collection
    return '12';
  }

  String _getInStockCount() {
    return _sellerProducts.where((p) => p.isInStock == true).length.toString();
  }

  String _getTotalViews() {
    // Mock data
    return '1,245';
  }

  String _getBestSeller() {
    if (_sellerProducts.isEmpty) return 'N/A';
    var bestSeller = _sellerProducts.reduce((a, b) => a.price > b.price ? a : b);
    return bestSeller.name.length > 10 
        ? '${bestSeller.name.substring(0, 10)}...' 
        : bestSeller.name;
  }

  String _getAverageRating() {
    if (_sellerProducts.isEmpty) return '0.0';
    double total = 0;
    for (var product in _sellerProducts) {
      total += product.rating;
    }
    return (total / _sellerProducts.length).toStringAsFixed(1);
  }

  void _navigateToAddProduct() {
    // This would navigate to your seller dashboard's add product page
    // You might want to use Navigator.push or show a dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Product'),
        content: const Text('Redirecting to seller dashboard to add product...'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

extension on Object {
  withOpacity(double d) {}
}