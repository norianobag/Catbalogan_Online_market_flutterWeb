import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';
import 'seller_models.dart';

// Define StoreProduct class at top-level
class StoreProduct {
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final bool availableForPickup;
  final bool availableForDelivery;
  final int stock;
  final String? id;
  final String? sellerId;
  final String? storeId;
  final String? storeName;
  final String? source;
  final String? sellerName;
  final double? rating;
  final String? location;
  final int? reviewCount;
  final String? storeType;
  final String? storePhone;
  final String? storeHours;

  StoreProduct({
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.availableForPickup,
    required this.availableForDelivery,
    required this.stock,
    this.id,
    this.sellerId,
    this.storeId,
    this.storeName,
    this.source,
    this.sellerName,
    this.rating,
    this.location,
    this.reviewCount,
    this.storeType,
    this.storePhone,
    this.storeHours,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'category': category,
      'availableForPickup': availableForPickup,
      'availableForDelivery': availableForDelivery,
      'stock': stock,
      'sellerId': sellerId,
      'storeId': storeId,
      'storeName': storeName,
      'source': source,
      'sellerName': sellerName,
      'rating': rating ?? 0.0,
      'location': location ?? 'Catbalogan, Samar',
      'reviewCount': reviewCount ?? 0,
      'isInStock': stock > 0,
      'status': stock > 0 ? 'Active' : 'Out of Stock',
      'storeType': storeType,
      'storePhone': storePhone,
      'storeHours': storeHours,
    };
  }

  static StoreProduct fromMap(Map<String, dynamic> data, String? docId) {
    return StoreProduct(
      id: docId,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      imageUrl: data['imageUrl'] ?? '',
      category: data['category'] ?? '',
      availableForPickup: data['availableForPickup'] ?? true,
      availableForDelivery: data['availableForDelivery'] ?? true,
      stock: data['stock'] ?? 0,
      sellerId: data['sellerId'],
      storeId: data['storeId'],
      storeName: data['storeName'],
      source: data['source'],
      sellerName: data['sellerName'],
      rating: (data['rating'] ?? 0.0).toDouble(),
      location: data['location'],
      reviewCount: data['reviewCount'] ?? 0,
      storeType: data['storeType'],
      storePhone: data['storePhone'],
      storeHours: data['storeHours'],
    );
  }
}

// Define StoreInfo class for store directory
class StoreDirectoryInfo {
  final String id;
  final String storeName;
  final String description;
  final String address;
  final String contact;
  final double rating;
  final String category;
  final String type;
  final String logoUrl;
  final String bannerUrl;
  final String openHours;
  final bool deliveryAvailable;
  final bool pickupAvailable;
  final bool isActive;
  final int productCount;
  final bool featured;

  StoreDirectoryInfo({
    required this.id,
    required this.storeName,
    required this.description,
    required this.address,
    required this.contact,
    required this.rating,
    required this.category,
    required this.type,
    required this.logoUrl,
    required this.bannerUrl,
    required this.openHours,
    required this.deliveryAvailable,
    required this.pickupAvailable,
    required this.isActive,
    required this.productCount,
    required this.featured,
  });

  factory StoreDirectoryInfo.fromMap(Map<String, dynamic> data, String docId) {
    return StoreDirectoryInfo(
      id: docId,
      storeName: data['storeName'] ?? '',
      description: data['description'] ?? '',
      address: data['address'] ?? '',
      contact: data['contact'] ?? '',
      rating: (data['rating'] ?? 0.0).toDouble(),
      category: data['category'] ?? '',
      type: data['type'] ?? '',
      logoUrl: data['logoUrl'] ?? '',
      bannerUrl: data['bannerUrl'] ?? '',
      openHours: data['openHours'] ?? '',
      deliveryAvailable: data['deliveryAvailable'] ?? false,
      pickupAvailable: data['pickupAvailable'] ?? false,
      isActive: data['isActive'] ?? false,
      productCount: data['productCount'] ?? 0,
      featured: data['featured'] ?? false,
    );
  }
}

class SellerProducts extends StatefulWidget {
  final String sellerId;
  final StoreInfo storeInfo;

  const SellerProducts({
    super.key,
    required this.sellerId,
    required this.storeInfo, required Null Function(dynamic SellerProduct) onProductTapped,
  });

  @override
  State<SellerProducts> createState() => _SellerProductsState();
}

class _SellerProductsState extends State<SellerProducts> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  
  List<StoreProduct> _allProducts = [];
  List<StoreDirectoryInfo> _allStores = [];
  bool _isLoading = true;
  bool _isFirstLoad = false;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String _selectedStoreCategory = 'All Stores';
  bool _showStoresView = false;
  
  // Store categories with professional icons and colors
  final List<Map<String, dynamic>> _storeCategories = [
    {
      'name': 'All Stores',
      'icon': Icons.store_mall_directory,
      'color': Colors.blue,
      'count': 15,
      'gradient': [Colors.blue, Colors.blue.shade300],
    },
    {
      'name': 'Food & Delicacies',
      'icon': Icons.restaurant,
      'color': const Color(0xFFFF6B00),
      'count': 8,
      'gradient': [Color(0xFFFF6B00), Color(0xFFFF9800)],
    },
    {
      'name': 'Seafood Market',
      'icon': Icons.set_meal,
      'color': const Color(0xFF2196F3),
      'count': 4,
      'gradient': [Color(0xFF2196F3), Color(0xFF03A9F4)],
    },
    {
      'name': 'Handicrafts',
      'icon': Icons.handyman,
      'color': const Color(0xFF9C27B0),
      'count': 3,
      'gradient': [Color(0xFF9C27B0), Color(0xFFE91E63)],
    },
    {
      'name': 'Local Groceries',
      'icon': Icons.shopping_cart,
      'color': const Color(0xFF4CAF50),
      'count': 6,
      'gradient': [Color(0xFF4CAF50), Color(0xFF8BC34A)],
    },
    {
      'name': 'Farm Products',
      'icon': Icons.agriculture,
      'color': const Color(0xFF795548),
      'count': 2,
      'gradient': [Color(0xFF795548), Color(0xFFA1887F)],
    },
  ];

  // Product categories
  final List<String> _productCategories = [
    'All',
    'Food & Delicacies',
    'Seafood Market',
    'Handicrafts',
    'Local Groceries',
    'Farm Products',
    'Snacks',
    'Beverages',
  ];

  @override
  void initState() {
    super.initState();
    _initializeProducts();
    _loadAllStores();
  }

  Future<void> _loadAllStores() async {
    try {
      print('🏬 Loading all stores from Firestore...');
      
      final storesQuery = await _firestore
          .collection('stores')
          .where('isActive', isEqualTo: true)
          .orderBy('storeName')
          .get();
      
      print('📄 Found ${storesQuery.docs.length} stores in Firestore');
      
      _allStores = storesQuery.docs.map((doc) {
        return StoreDirectoryInfo.fromMap(doc.data(), doc.id);
      }).toList();
      
      setState(() {});
      
    } catch (e) {
      print('❌ Error loading stores: $e');
    }
  }

  Future<void> _initializeProducts() async {
    setState(() {
      _isLoading = true;
      _isFirstLoad = false;
      _allProducts.clear();
    });
    
    try {
      // Check if this is first load (no products exist yet)
      final existingProducts = await _firestore
          .collection('all_products_master')
          .limit(1)
          .get();
      
      if (existingProducts.docs.isEmpty) {
        print('🔄 First time load - creating all products...');
        _isFirstLoad = true;
        await _createInitialProducts();
      } else {
        // Check if store directory products exist
        final directoryProducts = await _firestore
            .collection('directory_products')
            .limit(1)
            .get();
        
        if (directoryProducts.docs.isEmpty) {
          print('🏪 No store directory products found - creating them...');
          await _createStoreDirectoryProducts();
        }
      }
      
      // Load all products from Firebase
      await _loadAllProductsFromFirebase();
    } catch (e) {
      print('❌ Error initializing products: $e');
      // Try to create products even if there's an error loading
      if (_allProducts.isEmpty) {
        await _createInitialProducts();
        await _loadAllProductsFromFirebase();
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _createInitialProducts() async {
    try {
      print('🚀 Creating initial sample products...');
      
      // Define all sample products
      final List<Map<String, dynamic>> sampleProducts = [
        {
          'name': 'Binagol',
          'description': 'Traditional Samar delicacy made from grated taro, coconut milk, and sugar, cooked in bamboo tubes.',
          'price': 120.00,
          'imageUrl': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&h=400&fit=crop',
          'category': 'Food & Delicacies',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 25,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.8,
          'location': 'Catbalogan, Samar',
          'reviewCount': 12,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Moron',
          'description': 'Sweet rice cake with chocolate swirls, a popular Eastern Visayas delicacy.',
          'price': 85.00,
          'imageUrl': 'https://images.unsplash.com/photo-1555507032-7efcfc661c7c?w=600&h=400&fit=crop',
          'category': 'Food & Delicacies',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 30,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.6,
          'location': 'Catbalogan, Samar',
          'reviewCount': 8,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Banana Chips',
          'description': 'Crispy fried banana slices with just the right amount of sweetness.',
          'price': 65.00,
          'imageUrl': 'https://images.unsplash.com/photo-1587132135057-6a04c54c1bb4?w=600&h=400&fit=crop',
          'category': 'Snacks',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 50,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.4,
          'location': 'Catbalogan, Samar',
          'reviewCount': 15,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Buri Bag',
          'description': 'Handwoven bag made from buri palm, traditional Samar handicraft.',
          'price': 350.00,
          'imageUrl': 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=600&h=400&fit=crop',
          'category': 'Handicrafts',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 15,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.9,
          'location': 'Catbalogan, Samar',
          'reviewCount': 6,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Fresh Tuna',
          'description': 'Freshly caught tuna from Samar Sea, perfect for kinilaw or grilling.',
          'price': 280.00,
          'imageUrl': 'https://images.unsplash.com/photo-1599084993091-1cb5c0721cc6?w=600&h=400&fit=crop',
          'category': 'Seafood Market',
          'availableForPickup': true,
          'availableForDelivery': false,
          'stock': 20,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.7,
          'location': 'Catbalogan, Samar',
          'reviewCount': 18,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Coconut Vinegar',
          'description': 'Traditional coconut vinegar, perfect for cooking and dipping sauces.',
          'price': 45.00,
          'imageUrl': 'https://images.unsplash.com/photo-1615471618986-2045ee0e8e5c?w=600&h=400&fit=crop',
          'category': 'Local Groceries',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 100,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.5,
          'location': 'Catbalogan, Samar',
          'reviewCount': 9,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Pili Nuts',
          'description': 'Premium pili nuts from Samar, roasted and salted.',
          'price': 180.00,
          'imageUrl': 'https://images.unsplash.com/photo-1615485738614-8ec1fe8f8e07?w=600&h=400&fit=crop',
          'category': 'Food & Delicacies',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 40,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.8,
          'location': 'Catbalogan, Samar',
          'reviewCount': 14,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Bamboo Crafts',
          'description': 'Handcrafted bamboo items made by local artisans.',
          'price': 220.00,
          'imageUrl': 'https://images.unsplash.com/photo-1586023492125-27b2c045efd7?w=600&h=400&fit=crop',
          'category': 'Handicrafts',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 18,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'sample',
          'rating': 4.7,
          'location': 'Catbalogan, Samar',
          'reviewCount': 7,
          'isInStock': true,
          'status': 'Active',
        }
      ];

      // Create trending products
      final List<Map<String, dynamic>> trendingProducts = [
        {
          'name': 'Fresh Pasayan (Shrimp)',
          'description': 'Freshly caught shrimp from Maqueda Bay, perfect for sinigang or grilled dishes.',
          'price': 350.00,
          'imageUrl': 'https://images.unsplash.com/photo-1544551763-46a013bb70d5?w=600&h=400&fit=crop',
          'category': 'Seafood Market',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 30,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'trending',
          'rating': 4.8,
          'location': 'Catbalogan, Samar',
          'reviewCount': 25,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Waray Banig (Mat)',
          'description': 'Handwoven sleeping mat with traditional Waray patterns.',
          'price': 450.00,
          'imageUrl': 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=600&h=400&fit=crop',
          'category': 'Handicrafts',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 15,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'trending',
          'rating': 4.7,
          'location': 'Brgy. 7, Catbalogan',
          'reviewCount': 11,
          'isInStock': true,
          'status': 'Active',
        },
        {
          'name': 'Smoked Tinapa',
          'description': 'Locally smoked fish using traditional methods.',
          'price': 120.00,
          'imageUrl': 'https://images.unsplash.com/photo-1599084993091-1cb5c0721cc6?w=600&h=400&fit=crop',
          'category': 'Food & Delicacies',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 40,
          'sellerName': widget.storeInfo.storeName,
          'sellerId': widget.sellerId,
          'storeId': widget.storeInfo.id,
          'storeName': widget.storeInfo.storeName,
          'source': 'trending',
          'rating': 4.5,
          'location': 'Coastal Road, Catbalogan',
          'reviewCount': 19,
          'isInStock': true,
          'status': 'Active',
        }
      ];

      // Add all products to Firestore
      for (final product in [...sampleProducts, ...trendingProducts]) {
        // Add to master collection
        await _firestore.collection('all_products_master').add({
          ...product,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        
        // Also add to seller's personal collection
        await _firestore.collection('all_products').add({
          ...product,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        
        print('✅ Created product: ${product['name']}');
      }

      // Create store directory products
      await _createStoreDirectoryProducts();
      
      print('🎉 Successfully created all initial products!');
      
    } catch (e) {
      print('❌ Error creating initial products: $e');
      throw e;
    }
  }

  Future<void> _createStoreDirectoryProducts() async {
    try {
      print('🏪 Creating store directory products...');
      
      // Store directory products with specific store information
      final List<Map<String, dynamic>> storeDirectoryProducts = [
        {
          'name': 'Snacks Combo Pack',
          'description': 'Assorted local snacks and chips from Sweetsell Mini Mart',
          'price': 150.00,
          'imageUrl': 'https://images.unsplash.com/photo-1556909114-4d0d853e5e28?w=300&h=200&fit=crop',
          'category': 'Local Groceries',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 50,
          'sellerName': 'Sweetsell Mini Mart',
          'sellerId': widget.sellerId,
          'storeId': 'store_sweetsell',
          'storeName': 'Sweetsell Mini Mart',
          'source': 'directory',
          'rating': 4.2,
          'location': 'Catbalogan City Proper',
          'reviewCount': 7,
          'isInStock': true,
          'status': 'Active',
          'storeType': 'Grocery',
          'storePhone': '(055) 543 8808',
          'storeHours': '7:00 AM - 9:00 PM',
        },
        {
          'name': 'Bottled Water (1L)',
          'description': 'Purified drinking water from Sweetsell Mini Mart',
          'price': 25.00,
          'imageUrl': 'https://images.unsplash.com/photo-1523362628745-0c100150b504?w=300&h=200&fit=crop',
          'category': 'Local Groceries',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 200,
          'sellerName': 'Sweetsell Mini Mart',
          'sellerId': widget.sellerId,
          'storeId': 'store_sweetsell',
          'storeName': 'Sweetsell Mini Mart',
          'source': 'directory',
          'rating': 4.2,
          'location': 'Catbalogan City Proper',
          'reviewCount': 12,
          'isInStock': true,
          'status': 'Active',
          'storeType': 'Grocery',
          'storePhone': '(055) 543 8808',
          'storeHours': '7:00 AM - 9:00 PM',
        },
        {
          'name': 'Instant Noodles Pack',
          'description': 'Pack of 10 assorted instant noodles from Sweetsell Mini Mart',
          'price': 85.00,
          'imageUrl': 'https://images.unsplash.com/photo-1612927601601-6638404737ce?w=300&h=200&fit=crop',
          'category': 'Local Groceries',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 100,
          'sellerName': 'Sweetsell Mini Mart',
          'sellerId': widget.sellerId,
          'storeId': 'store_sweetsell',
          'storeName': 'Sweetsell Mini Mart',
          'source': 'directory',
          'rating': 4.2,
          'location': 'Catbalogan City Proper',
          'reviewCount': 9,
          'isInStock': true,
          'status': 'Active',
          'storeType': 'Grocery',
          'storePhone': '(055) 543 8808',
          'storeHours': '7:00 AM - 9:00 PM',
        },
        {
          'name': 'Chickenjoy Meal',
          'description': '2-piece chicken with rice and drink from Jollibee',
          'price': 120.00,
          'imageUrl': 'https://images.unsplash.com/photo-1562967914-608f82629710?w=300&h=200&fit=crop',
          'category': 'Food & Delicacies',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 100,
          'sellerName': 'Jollibee - Catbalogan',
          'sellerId': widget.sellerId,
          'storeId': 'store_jollibee',
          'storeName': 'Jollibee - Catbalogan',
          'source': 'directory',
          'rating': 4.7,
          'location': 'Catbalogan City Proper',
          'reviewCount': 45,
          'isInStock': true,
          'status': 'Active',
          'storeType': 'Fast Food',
          'storePhone': '(055) 543-8810',
          'storeHours': '7:00 AM - 10:00 PM',
        },
        {
          'name': 'Jolly Spaghetti',
          'description': 'Sweet-style Filipino spaghetti from Jollibee',
          'price': 85.00,
          'imageUrl': 'https://images.unsplash.com/photo-1563379926898-05f4575a45d8?w=300&h=200&fit=crop',
          'category': 'Food & Delicacies',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 80,
          'sellerName': 'Jollibee - Catbalogan',
          'sellerId': widget.sellerId,
          'storeId': 'store_jollibee',
          'storeName': 'Jollibee - Catbalogan',
          'source': 'directory',
          'rating': 4.7,
          'location': 'Catbalogan City Proper',
          'reviewCount': 38,
          'isInStock': true,
          'status': 'Active',
          'storeType': 'Fast Food',
          'storePhone': '(055) 543-8810',
          'storeHours': '7:00 AM - 10:00 PM',
        },
        {
          'name': 'Fresh Vegetables Pack',
          'description': 'Assorted fresh local vegetables from Mom\'s Grocery',
          'price': 120.00,
          'imageUrl': 'https://images.unsplash.com/photo-1598300042247-d088f8ab3a91?w=300&h=200&fit=crop',
          'category': 'Farm Products',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 40,
          'sellerName': 'Mom\'s Grocery',
          'sellerId': widget.sellerId,
          'storeId': 'store_moms_grocery',
          'storeName': 'Mom\'s Grocery',
          'source': 'directory',
          'rating': 4.0,
          'location': 'Brgy. 5, Catbalogan',
          'reviewCount': 6,
          'isInStock': true,
          'status': 'Active',
          'storeType': 'Grocery',
          'storePhone': '0917-123-4567',
          'storeHours': '8:00 AM - 8:00 PM',
        },
        {
          'name': 'Burger Steak',
          'description': 'Delicious burger steak meal from Jollibee',
          'price': 75.00,
          'imageUrl': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=300&h=200&fit=crop',
          'category': 'Food & Delicacies',
          'availableForPickup': true,
          'availableForDelivery': true,
          'stock': 60,
          'sellerName': 'Jollibee - Catbalogan',
          'sellerId': widget.sellerId,
          'storeId': 'store_jollibee',
          'storeName': 'Jollibee - Catbalogan',
          'source': 'directory',
          'rating': 4.7,
          'location': 'Catbalogan City Proper',
          'reviewCount': 28,
          'isInStock': true,
          'status': 'Active',
          'storeType': 'Fast Food',
          'storePhone': '(055) 543-8810',
          'storeHours': '7:00 AM - 10:00 PM',
        },
      ];

      // Add store directory products to Firestore
      for (final product in storeDirectoryProducts) {
        // Check if product already exists
        final existingQuery = await _firestore
            .collection('all_products_master')
            .where('name', isEqualTo: product['name'])
            .where('source', isEqualTo: 'directory')
            .limit(1)
            .get();
        
        if (existingQuery.docs.isEmpty) {
          // Add to master collection
          await _firestore.collection('all_products_master').add({
            ...product,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          
          // Also add to seller's personal collection
          await _firestore.collection('all_products').add({
            ...product,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          
          // Add to directory products collection
          await _firestore.collection('directory_products').add({
            ...product,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          
          print('🏪 Created directory product: ${product['name']}');
        }
      }

      // Also create store information
      await _createStoreDirectoryStores();
      
      print('✅ Successfully created store directory products!');
    } catch (e) {
      print('❌ Error creating store directory products: $e');
    }
  }

  Future<void> _createStoreDirectoryStores() async {
    try {
      print('🏬 Creating store directory stores...');
      
      final List<Map<String, dynamic>> stores = [
        {
          'id': 'store_sweetsell',
          'storeName': 'Sweetsell Mini Mart',
          'sellerId': widget.sellerId,
          'description': 'Convenience store / mini-mart / grocery with wide selection',
          'address': 'Catbalogan City Proper',
          'contact': '(055) 543 8808',
          'rating': 4.2,
          'category': 'Grocery',
          'type': 'Grocery',
          'logoUrl': 'https://images.unsplash.com/photo-1601597111158-2fceff292cdc?w=400&h=300&fit=crop',
          'bannerUrl': 'https://images.unsplash.com/photo-1601597111158-2fceff292cdc?w=1200&h=400&fit=crop',
          'openHours': '7:00 AM - 9:00 PM',
          'deliveryAvailable': true,
          'pickupAvailable': true,
          'isActive': true,
          'productCount': 15,
          'featured': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'store_jollibee',
          'storeName': 'Jollibee - Catbalogan',
          'sellerId': widget.sellerId,
          'description': 'Fast-food / ready meals / delivery available',
          'address': 'Catbalogan City Proper',
          'contact': '(055) 543-8810',
          'rating': 4.7,
          'category': 'Fast Food',
          'type': 'Fast Food',
          'logoUrl': 'https://images.unsplash.com/photo-1572802419224-296b0aeee0d9?w=400&h=300&fit=crop',
          'bannerUrl': 'https://images.unsplash.com/photo-1572802419224-296b0aeee0d9?w=1200&h=400&fit=crop',
          'openHours': '7:00 AM - 10:00 PM',
          'deliveryAvailable': true,
          'pickupAvailable': true,
          'isActive': true,
          'productCount': 12,
          'featured': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'store_moms_grocery',
          'storeName': 'Mom\'s Grocery',
          'sellerId': widget.sellerId,
          'description': 'Family-owned grocery / convenience store',
          'address': 'Brgy. 5, Catbalogan',
          'contact': '0917-123-4567',
          'rating': 4.0,
          'category': 'Grocery',
          'type': 'Grocery',
          'logoUrl': 'https://images.unsplash.com/photo-1601597111158-2fceff292cdc?w=400&h=300&fit=crop',
          'bannerUrl': 'https://images.unsplash.com/photo-1601597111158-2fceff292cdc?w=1200&h=400&fit=crop',
          'openHours': '8:00 AM - 8:00 PM',
          'deliveryAvailable': true,
          'pickupAvailable': true,
          'isActive': true,
          'productCount': 8,
          'featured': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'store_casianos',
          'storeName': 'Casiano Grocery',
          'sellerId': widget.sellerId,
          'description': 'Top grocery store in Catbalogan with premium selection',
          'address': 'Downtown Catbalogan',
          'contact': '(055) 543-9900',
          'rating': 4.5,
          'category': 'Grocery',
          'type': 'Grocery',
          'logoUrl': 'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=400&h=300&fit=crop',
          'bannerUrl': 'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=1200&h=400&fit=crop',
          'openHours': '7:30 AM - 9:30 PM',
          'deliveryAvailable': true,
          'pickupAvailable': true,
          'isActive': true,
          'productCount': 20,
          'featured': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'store_kmac',
          'storeName': 'Kmac Convenience Store',
          'sellerId': widget.sellerId,
          'description': '24/7 convenience store / grocery-type shop',
          'address': 'Rizal Avenue',
          'contact': '0922-987-6543',
          'rating': 4.1,
          'category': 'Grocery',
          'type': 'Grocery',
          'logoUrl': 'https://images.unsplash.com/photo-1601597111158-2fceff292cdc?w=400&h=300&fit=crop',
          'bannerUrl': 'https://images.unsplash.com/photo-1601597111158-2fceff292cdc?w=1200&h=400&fit=crop',
          'openHours': '24/7',
          'deliveryAvailable': false,
          'pickupAvailable': true,
          'isActive': true,
          'productCount': 10,
          'featured': false,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'store_kolcow',
          'storeName': 'Kolcow Milktea and Waffles',
          'sellerId': widget.sellerId,
          'description': 'Premium beverages / snacks, orderable online',
          'address': 'Catbalogan City Proper',
          'contact': '0918-765-4321',
          'rating': 4.3,
          'category': 'Beverages',
          'type': 'Beverages',
          'logoUrl': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400&h=300&fit=crop',
          'bannerUrl': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=1200&h=400&fit=crop',
          'openHours': '10:00 AM - 9:00 PM',
          'deliveryAvailable': true,
          'pickupAvailable': true,
          'isActive': true,
          'productCount': 15,
          'featured': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'store_mare_monte',
          'storeName': 'Mare e Monte Restaurant',
          'sellerId': widget.sellerId,
          'description': 'Fine dining restaurant, food ordering available',
          'address': 'Catbalogan City Proper',
          'contact': '(055) 543-8820',
          'rating': 4.6,
          'category': 'Restaurants',
          'type': 'Restaurants',
          'logoUrl': 'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=400&h=300&fit=crop',
          'bannerUrl': 'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=1200&h=400&fit=crop',
          'openHours': '11:00 AM - 10:00 PM',
          'deliveryAvailable': true,
          'pickupAvailable': true,
          'isActive': true,
          'productCount': 25,
          'featured': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      ];

      for (final store in stores) {
        // Check if store already exists
        final storeDoc = await _firestore.collection('stores').doc(store['id']).get();
        
        if (!storeDoc.exists) {
          await _firestore.collection('stores').doc(store['id']).set(store);
          print('🏬 Created store: ${store['storeName']}');
        }
      }
      
      print('✅ Successfully created store directory stores!');
    } catch (e) {
      print('❌ Error creating store directory stores: $e');
    }
  }

  Future<void> _loadAllProductsFromFirebase() async {
    try {
      print('🔍 Loading all products from Firebase...');
      
      // Load from master collection (all products)
      final masterQuery = await _firestore
          .collection('all_products_master')
          .orderBy('name')
          .get();
      
      print('📄 Found ${masterQuery.docs.length} products in master collection');
      
      _allProducts = masterQuery.docs.map((doc) {
        return StoreProduct.fromMap(doc.data(), doc.id);
      }).toList();
      
      // Also load from directory_products collection to ensure we get all
      try {
        final directoryQuery = await _firestore
            .collection('directory_products')
            .get();
        
        print('🏪 Found ${directoryQuery.docs.length} directory products');
        
        for (final doc in directoryQuery.docs) {
          final data = doc.data();
          // Check if this product is already in our list
          if (!_allProducts.any((p) => p.name == data['name'] && p.source == 'directory')) {
            _allProducts.add(StoreProduct.fromMap(data, doc.id));
          }
        }
      } catch (e) {
        print('⚠️ Error loading directory products: $e');
      }
      
      print('✅ Successfully loaded ${_allProducts.length} products');
      
    } catch (e) {
      print('❌ Error loading products from Firebase: $e');
      // Fallback: Try loading from seller's personal collection
      try {
        final sellerQuery = await _firestore
            .collection('all_products')
            .where('sellerId', isEqualTo: widget.sellerId)
            .get();
        
        _allProducts = sellerQuery.docs.map((doc) {
          return StoreProduct.fromMap(doc.data(), doc.id);
        }).toList();
        
        print('✅ Loaded ${_allProducts.length} products from seller collection');
      } catch (e2) {
        print('❌ Error loading from seller collection: $e2');
        _allProducts = [];
      }
    }
  }

  // Filter stores based on selected category
  List<StoreDirectoryInfo> get _filteredStores {
    var filtered = _allStores;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((store) {
        return store.storeName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               store.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               store.address.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               store.category.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Apply category filter
    if (_selectedStoreCategory != 'All Stores') {
      filtered = filtered.where((store) => store.category == _selectedStoreCategory).toList();
    }

    // Sort by rating (descending) then by name
    filtered.sort((a, b) {
      if (b.rating != a.rating) {
        return b.rating.compareTo(a.rating);
      }
      return a.storeName.compareTo(b.storeName);
    });

    return filtered;
  }

  // Filter products based on search and category
  List<StoreProduct> get _filteredProducts {
    var filtered = _allProducts;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((product) {
        return product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               product.category.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               product.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               (product.location?.toLowerCase() ?? '').contains(_searchQuery.toLowerCase()) ||
               (product.storeName?.toLowerCase() ?? '').contains(_searchQuery.toLowerCase()) ||
               (product.storeType?.toLowerCase() ?? '').contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Apply category filter
    if (_selectedCategory != 'All') {
      filtered = filtered.where((product) => product.category == _selectedCategory).toList();
    }

    // Sort by name
    filtered.sort((a, b) => a.name.compareTo(b.name));

    return filtered;
  }

  Future<void> _addNewProduct() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final categoryController = TextEditingController();
    final priceController = TextEditingController();
    final stockController = TextEditingController();
    final locationController = TextEditingController(text: 'Catbalogan, Samar');
    Uint8List? _selectedImageBytes;
    String? _selectedFileName;
    bool _isUploading = false;
    String? _uploadError;
    bool _availableForPickup = true;
    bool _availableForDelivery = true;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Add New Product'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Image Picker
                  GestureDetector(
                    onTap: () async {
                      try {
                        FilePickerResult? result = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                          allowMultiple: false,
                          withData: true,
                        );
                        
                        if (result != null && result.files.isNotEmpty) {
                          final file = result.files.first;
                          print('📁 File selected: ${file.name}, size: ${file.size} bytes');
                          
                          if (file.bytes != null && file.bytes!.isNotEmpty) {
                            setState(() {
                              _selectedImageBytes = file.bytes;
                              _selectedFileName = file.name;
                              _uploadError = null;
                            });
                            print('✅ Image loaded successfully');
                          } else {
                            print('❌ No bytes in file');
                            setState(() {
                              _uploadError = 'Failed to read image file';
                            });
                          }
                        } else {
                          print('❌ No file selected');
                        }
                      } catch (e) {
                        print('❌ Error picking image: $e');
                        setState(() {
                          _uploadError = 'Failed to select image: $e';
                        });
                      }
                    },
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: _selectedImageBytes != null
                          ? Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    image: DecorationImage(
                                      image: MemoryImage(_selectedImageBytes!),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.white, size: 20),
                                      onPressed: () async {
                                        try {
                                          FilePickerResult? result = await FilePicker.platform.pickFiles(
                                            type: FileType.image,
                                            allowMultiple: false,
                                            withData: true,
                                          );
                                          
                                          if (result != null && result.files.isNotEmpty) {
                                            final file = result.files.first;
                                            if (file.bytes != null) {
                                              setState(() {
                                                _selectedImageBytes = file.bytes;
                                                _selectedFileName = file.name;
                                              });
                                            }
                                          }
                                        } catch (e) {
                                          print('❌ Error picking image: $e');
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate,
                                  size: 48,
                                  color: Colors.grey.shade600,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Tap to add product image',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Supports: JPG, PNG, GIF, WebP',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  
                  if (_uploadError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _uploadError!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  
                  if (_selectedFileName != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Selected: $_selectedFileName',
                      style: TextStyle(
                        color: Colors.green[700],
                        fontSize: 12,
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Product Name *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: categoryController.text.isEmpty ? null : categoryController.text,
                    onChanged: (value) {
                      categoryController.text = value ?? '';
                    },
                    items: _productCategories
                        .where((cat) => cat != 'All')
                        .map((category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ))
                        .toList(),
                    decoration: const InputDecoration(
                      labelText: 'Category *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceController,
                    decoration: const InputDecoration(
                      labelText: 'Price (₱) *',
                      border: OutlineInputBorder(),
                      prefixText: '₱',
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: stockController,
                    decoration: const InputDecoration(
                      labelText: 'Initial Stock *',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationController,
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      border: OutlineInputBorder(),
                      hintText: 'Catbalogan, Samar',
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Availability Options
                  Row(
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          title: const Text('Available for Pickup'),
                          value: _availableForPickup,
                          onChanged: (value) {
                            setState(() {
                              _availableForPickup = value ?? true;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: CheckboxListTile(
                          title: const Text('Available for Delivery'),
                          value: _availableForDelivery,
                          onChanged: (value) {
                            setState(() {
                              _availableForDelivery = value ?? true;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: _isUploading ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: _isUploading ? null : () async {
                  if (nameController.text.isEmpty ||
                      categoryController.text.isEmpty ||
                      priceController.text.isEmpty ||
                      stockController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please fill in all required fields (*)'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final price = double.tryParse(priceController.text) ?? 0.0;
                  final stock = int.tryParse(stockController.text) ?? 0;
                  
                  if (price <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Price must be greater than 0'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  if (stock < 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Stock cannot be negative'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  setState(() => _isUploading = true);

                  String imageUrl = '';
                  
                  if (_selectedImageBytes != null && _selectedImageBytes!.isNotEmpty) {
                    try {
                      print('📤 Uploading image to Firebase Storage...');
                      imageUrl = await _uploadImageToFirebaseStorage(
                        _selectedImageBytes!, 
                        _selectedFileName
                      );
                      print('✅ Image uploaded successfully: $imageUrl');
                    } catch (e) {
                      print('❌ Image upload failed: $e');
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Image upload failed: $e'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    }
                  } else {
                    print('ℹ️ No image selected, using default');
                    // Use default image if none selected
                    imageUrl = 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=600&h=400&fit=crop';
                  }

                  try {
                    final productData = {
                      'name': nameController.text.trim(),
                      'description': descriptionController.text.trim(),
                      'category': categoryController.text.trim(),
                      'price': price,
                      'stock': stock,
                      'status': stock > 0 ? 'Active' : 'Out of Stock',
                      'imageUrl': imageUrl,
                      'sellerId': widget.sellerId,
                      'storeId': widget.storeInfo.id,
                      'storeName': widget.storeInfo.storeName,
                      'sellerName': widget.storeInfo.storeName,
                      'isInStock': stock > 0,
                      'rating': 0.0,
                      'reviewCount': 0,
                      'availableForPickup': _availableForPickup,
                      'availableForDelivery': _availableForDelivery,
                      'location': locationController.text.trim(),
                      'source': 'seller_created',
                      'createdAt': FieldValue.serverTimestamp(),
                      'updatedAt': FieldValue.serverTimestamp(),
                    };

                    print('📝 Saving product to Firestore...');
                    
                    // Add to master collection
                    final masterDocRef = await _firestore.collection('all_products_master').add(productData);
                    
                    // Also add to seller's personal collection
                    await _firestore.collection('all_products').add({
                      ...productData,
                      'masterId': masterDocRef.id,
                    });
                    
                    // Add to local list
                    final newProduct = StoreProduct.fromMap(productData, masterDocRef.id);
                    
                    setState(() {
                      _allProducts.insert(0, newProduct);
                    });
                    
                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('"${nameController.text}" added successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    print('❌ Error saving product: $e');
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to save product: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isUploading = false);
                    }
                  }
                },
                child: _isUploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Product'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editProduct(StoreProduct product) async {
    final nameController = TextEditingController(text: product.name);
    final descriptionController = TextEditingController(text: product.description);
    final categoryController = TextEditingController(text: product.category);
    final priceController = TextEditingController(text: product.price.toString());
    final stockController = TextEditingController(text: product.stock.toString());
    final locationController = TextEditingController(text: product.location ?? 'Catbalogan, Samar');
    Uint8List? _selectedImageBytes;
    String? _selectedFileName;
    String? currentImageUrl = product.imageUrl;
    bool _isUploading = false;
    String? _uploadError;
    bool _availableForPickup = product.availableForPickup;
    bool _availableForDelivery = product.availableForDelivery;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Product'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Image Picker
                  GestureDetector(
                    onTap: () async {
                      try {
                        FilePickerResult? result = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                          allowMultiple: false,
                          withData: true,
                        );
                        
                        if (result != null && result.files.isNotEmpty) {
                          final file = result.files.first;
                          print('📁 File selected for edit: ${file.name}');
                          setState(() {
                            _selectedImageBytes = file.bytes;
                            _selectedFileName = file.name;
                            currentImageUrl = null;
                            _uploadError = null;
                          });
                        }
                      } catch (e) {
                        setState(() {
                          _uploadError = 'Failed to select image: $e';
                        });
                      }
                    },
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: _selectedImageBytes != null
                          ? Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    image: DecorationImage(
                                      image: MemoryImage(_selectedImageBytes!),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.white, size: 20),
                                      onPressed: () async {
                                        try {
                                          FilePickerResult? result = await FilePicker.platform.pickFiles(
                                            type: FileType.image,
                                            allowMultiple: false,
                                            withData: true,
                                          );
                                          
                                          if (result != null && result.files.isNotEmpty) {
                                            final file = result.files.first;
                                            setState(() {
                                              _selectedImageBytes = file.bytes;
                                              _selectedFileName = file.name;
                                            });
                                          }
                                        } catch (e) {
                                          print('❌ Error picking image: $e');
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : currentImageUrl != null && currentImageUrl!.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    currentImageUrl!,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Center(
                                        child: CircularProgressIndicator(
                                          value: loadingProgress.expectedTotalBytes != null
                                              ? loadingProgress.cumulativeBytesLoaded /
                                                  loadingProgress.expectedTotalBytes!
                                              : null,
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        color: Colors.grey[200],
                                        child: const Icon(
                                          Icons.broken_image,
                                          size: 48,
                                          color: Colors.grey,
                                        ),
                                      );
                                    },
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate,
                                      size: 48,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Tap to add product image',
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                    ),
                  ),
                  
                  if (_uploadError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _uploadError!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  
                  if (_selectedFileName != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Selected: $_selectedFileName',
                      style: TextStyle(
                        color: Colors.green[700],
                        fontSize: 12,
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Product Name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: categoryController.text.isEmpty ? null : categoryController.text,
                    onChanged: (value) {
                      categoryController.text = value ?? '';
                    },
                    items: _productCategories
                        .where((cat) => cat != 'All')
                        .map((category) => DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ))
                        .toList(),
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceController,
                    decoration: const InputDecoration(
                      labelText: 'Price',
                      border: OutlineInputBorder(),
                      prefixText: '₱',
                    ),
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: stockController,
                    decoration: const InputDecoration(
                      labelText: 'Stock',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationController,
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Availability Options
                  Row(
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          title: const Text('Available for Pickup'),
                          value: _availableForPickup,
                          onChanged: (value) {
                            setState(() {
                              _availableForPickup = value ?? true;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: CheckboxListTile(
                          title: const Text('Available for Delivery'),
                          value: _availableForDelivery,
                          onChanged: (value) {
                            setState(() {
                              _availableForDelivery = value ?? true;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  
                  // Source info
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Source: ${product.source ?? 'seller_created'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: _isUploading ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: _isUploading ? null : () async {
                  // Validate required fields
                  if (nameController.text.isEmpty ||
                      categoryController.text.isEmpty ||
                      priceController.text.isEmpty ||
                      stockController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Please fill in all required fields'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  final price = double.tryParse(priceController.text) ?? 0.0;
                  final stock = int.tryParse(stockController.text) ?? 0;
                  
                  if (price <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Price must be greater than 0'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }
                  
                  if (stock < 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Stock cannot be negative'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    return;
                  }

                  setState(() => _isUploading = true);
                  
                  try {
                    String imageUrl = currentImageUrl ?? '';
                    
                    // Upload new image if selected
                    if (_selectedImageBytes != null && _selectedImageBytes!.isNotEmpty) {
                      try {
                        print('📤 Uploading new image for product...');
                        imageUrl = await _uploadImageToFirebaseStorage(_selectedImageBytes!, _selectedFileName);
                        print('✅ New image uploaded: $imageUrl');
                      } catch (e) {
                        print('❌ Error uploading new image: $e');
                        // Continue with old image URL
                      }
                    }

                    final updateData = {
                      'name': nameController.text.trim(),
                      'description': descriptionController.text.trim(),
                      'category': categoryController.text.trim(),
                      'price': price,
                      'stock': stock,
                      'imageUrl': imageUrl,
                      'location': locationController.text.trim(),
                      'availableForPickup': _availableForPickup,
                      'availableForDelivery': _availableForDelivery,
                      'isInStock': stock > 0,
                      'status': stock > 0 ? 'Active' : 'Out of Stock',
                      'updatedAt': FieldValue.serverTimestamp(),
                    };

                    // Update in master collection
                    if (product.id != null) {
                      await _firestore.collection('all_products_master').doc(product.id).update(updateData);
                    }
                    
                    // Also update in seller's personal collection
                    final sellerQuery = await _firestore
                        .collection('all_products')
                        .where('sellerId', isEqualTo: widget.sellerId)
                        .where('name', isEqualTo: product.name)
                        .limit(1)
                        .get();
                    
                    if (sellerQuery.docs.isNotEmpty) {
                      await sellerQuery.docs.first.reference.update(updateData);
                    }

                    // Update local product
                    final updatedProduct = StoreProduct(
                      id: product.id,
                      name: nameController.text.trim(),
                      description: descriptionController.text.trim(),
                      price: price,
                      imageUrl: imageUrl,
                      category: categoryController.text.trim(),
                      availableForPickup: _availableForPickup,
                      availableForDelivery: _availableForDelivery,
                      stock: stock,
                      sellerId: product.sellerId ?? widget.sellerId,
                      storeId: product.storeId ?? widget.storeInfo.id,
                      storeName: product.storeName ?? widget.storeInfo.storeName,
                      source: product.source ?? 'seller_edited',
                      sellerName: product.sellerName ?? widget.storeInfo.storeName,
                      rating: product.rating,
                      location: locationController.text.trim(),
                      reviewCount: product.reviewCount,
                      storeType: product.storeType,
                      storePhone: product.storePhone,
                      storeHours: product.storeHours,
                    );
                    
                    final index = _allProducts.indexWhere((p) => p.id == product.id);
                    if (index != -1) {
                      setState(() {
                        _allProducts[index] = updatedProduct;
                      });
                    }

                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Product updated successfully'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    print('❌ Error updating product: $e');
                    if (mounted) {
                      setState(() => _isUploading = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error updating product: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
                child: _isUploading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _quickUpdateStock(StoreProduct product, int newStock) async {
    try {
      setState(() {
        // Update local product immediately for responsiveness
        final index = _allProducts.indexWhere((p) => p.id == product.id);
        if (index != -1) {
          _allProducts[index] = StoreProduct(
            id: product.id,
            name: product.name,
            description: product.description,
            price: product.price,
            imageUrl: product.imageUrl,
            category: product.category,
            availableForPickup: product.availableForPickup,
            availableForDelivery: product.availableForDelivery,
            stock: newStock,
            sellerId: product.sellerId,
            storeId: product.storeId,
            storeName: product.storeName,
            source: product.source,
            sellerName: product.sellerName,
            rating: product.rating,
            location: product.location,
            reviewCount: product.reviewCount,
            storeType: product.storeType,
            storePhone: product.storePhone,
            storeHours: product.storeHours,
          );
        }
      });

      final updateData = {
        'stock': newStock,
        'isInStock': newStock > 0,
        'status': newStock > 0 ? 'Active' : 'Out of Stock',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Update in master collection
      if (product.id != null) {
        await _firestore.collection('all_products_master').doc(product.id).update(updateData);
      }
      
      // Also update in seller's personal collection
      final sellerQuery = await _firestore
          .collection('all_products')
          .where('sellerId', isEqualTo: widget.sellerId)
          .where('name', isEqualTo: product.name)
          .limit(1)
          .get();
      
      if (sellerQuery.docs.isNotEmpty) {
        await sellerQuery.docs.first.reference.update(updateData);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stock updated to $newStock'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('❌ Error updating stock: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update stock: $e'),
          backgroundColor: Colors.red,
        ),
      );
      // Revert local change on error
      _initializeProducts();
    }
  }

  Future<void> _deleteProduct(StoreProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Are you sure you want to delete "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // Instead of deleting, update stock to 0 in master collection
        if (product.id != null) {
          await _firestore.collection('all_products_master').doc(product.id).update({
            'stock': 0,
            'isInStock': false,
            'status': 'Out of Stock',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        
        // Also update in seller's personal collection
        final sellerQuery = await _firestore
            .collection('all_products')
            .where('sellerId', isEqualTo: widget.sellerId)
            .where('name', isEqualTo: product.name)
            .limit(1)
            .get();
        
        if (sellerQuery.docs.isNotEmpty) {
          await sellerQuery.docs.first.reference.update({
            'stock': 0,
            'isInStock': false,
            'status': 'Out of Stock',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // Remove from local list
        setState(() {
          _allProducts.removeWhere((p) => p.id == product.id);
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product removed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error removing product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<String> _uploadImageToFirebaseStorage(Uint8List imageBytes, String? fileName) async {
    try {
      print('🚀 Starting Firebase Storage upload...');
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final safeFileName = fileName?.replaceAll(RegExp(r'[^a-zA-Z0-9\.\-]'), '_') ?? 'product_$timestamp.jpg';
      final storagePath = 'products/${widget.sellerId}/$timestamp-$safeFileName';
      
      print('📁 Storage path: $storagePath');
      
      final storageRef = _storage.ref().child(storagePath);
      
      // Determine content type
      String contentType = 'image/jpeg';
      final fileNameLower = fileName?.toLowerCase() ?? '';
      if (fileNameLower.endsWith('.png')) {
        contentType = 'image/png';
      } else if (fileNameLower.endsWith('.gif')) {
        contentType = 'image/gif';
      } else if (fileNameLower.endsWith('.webp')) {
        contentType = 'image/webp';
      }
      
      print('📊 Content type: $contentType');
      print('📦 File size: ${imageBytes.length} bytes');
      
      final metadata = SettableMetadata(
        contentType: contentType,
        customMetadata: {
          'uploadedBy': widget.sellerId,
          'storeName': widget.storeInfo.storeName,
          'uploadedAt': DateTime.now().toString(),
        },
      );
      
      print('📤 Uploading to Firebase Storage...');
      final uploadTask = storageRef.putData(imageBytes, metadata);
      
      // Listen for state changes
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        print('📡 Upload progress: ${snapshot.bytesTransferred}/${snapshot.totalBytes} '
              '(${(snapshot.bytesTransferred / snapshot.totalBytes * 100).toStringAsFixed(1)}%)');
      });
      
      final snapshot = await uploadTask;
      
      if (snapshot.state == TaskState.success) {
        print('✅ Upload successful! Getting download URL...');
        final downloadUrl = await snapshot.ref.getDownloadURL();
        print('🔗 Download URL: $downloadUrl');
        return downloadUrl;
      } else {
        throw Exception('Upload failed with state: ${snapshot.state}');
      }
    } catch (e) {
      print('❌ Firebase Storage upload error: $e');
      print('❌ Error details: ${e.toString()}');
      
      // Check for Firebase Storage permissions
      if (e.toString().contains('permission') || e.toString().contains('unauthorized')) {
        throw Exception('Please check Firebase Storage rules. Make sure you have write permissions.');
      }
      
      rethrow;
    }
  }

  Widget _buildProductCard(StoreProduct product, int index) {
    final source = product.source ?? 'seller_created';
    final stock = product.stock;
    final rating = product.rating ?? 0.0;
    
    // Determine source color and icon
    Color sourceColor;
    IconData sourceIcon;
    String sourceText;
    
    if (source == 'seller_created' || source == 'seller_firestore') {
      sourceColor = Colors.blue;
      sourceIcon = Icons.store;
      sourceText = 'Your Store';
    } else if (source == 'trending') {
      sourceColor = Colors.green;
      sourceIcon = Icons.trending_up;
      sourceText = 'Trending';
    } else if (source == 'sample') {
      sourceColor = Colors.purple;
      sourceIcon = Icons.shopping_bag;
      sourceText = 'Sample';
    } else if (source == 'directory' || source == 'store_directory') {
      sourceColor = Colors.orange;
      sourceIcon = Icons.business;
      sourceText = 'Directory';
    } else {
      sourceColor = Colors.blue;
      sourceIcon = Icons.store;
      sourceText = 'Your Product';
    }
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: sourceColor.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Product image with source indicator
          Stack(
            children: [
              Container(
                height: 180,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(11),
                  ),
                  image: product.imageUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(product.imageUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: product.imageUrl.isEmpty ? Colors.grey[200] : null,
                ),
                child: product.imageUrl.isEmpty
                    ? const Icon(Icons.shopping_bag, size: 40, color: Colors.grey)
                    : null,
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: sourceColor.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(sourceIcon, size: 12, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        sourceText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Stock indicator
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: stock > 0 ? Colors.green.withOpacity(0.9) : Colors.red.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${stock}pcs',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              // Rating indicator
              if (rating > 0)
                Positioned(
                  bottom: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, size: 12, color: Colors.white),
                        const SizedBox(width: 2),
                        Text(
                          rating.toStringAsFixed(1),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product name
                Text(
                  product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 4),
                
                // Store info
                Text(
                  product.storeName ?? product.sellerName ?? widget.storeInfo.storeName,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 8),
                
                // Description
                Text(
                  product.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 8),
                
                // Category and store type row
                Row(
                  children: [
                    // Category chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: sourceColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        product.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: sourceColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Store type chip
                    if (product.storeType != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.store, size: 10, color: Colors.orange),
                            const SizedBox(width: 2),
                            Text(
                              product.storeType!,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.orange[700],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                // Store hours
                if (product.storeHours != null)
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(
                        product.storeHours!,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                
                const SizedBox(height: 12),
                
                // Price and quick actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₱${product.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.green,
                      ),
                    ),
                    
                    // Quick stock update buttons
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove, size: 16),
                          onPressed: () {
                            if (stock > 0) {
                              _quickUpdateStock(product, stock - 1);
                            }
                          },
                          color: Colors.red,
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                        ),
                        
                        Container(
                          width: 40,
                          alignment: Alignment.center,
                          child: Text(
                            '$stock',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        
                        IconButton(
                          icon: const Icon(Icons.add, size: 16),
                          onPressed: () {
                            _quickUpdateStock(product, stock + 1);
                          },
                          color: Colors.green,
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                // Availability
                Row(
                  children: [
                    if (product.availableForPickup)
                      Container(
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.storefront, size: 10, color: Colors.blue),
                            const SizedBox(width: 2),
                            Text(
                              'Pickup',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.blue[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    
                    if (product.availableForDelivery)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.delivery_dining, size: 10, color: Colors.green),
                            const SizedBox(width: 2),
                            Text(
                              'Delivery',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.green[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Action buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _editProduct(product),
                        icon: const Icon(Icons.edit, size: 14),
                        label: const Text('Edit'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                      ),
                    ),
                    
                    const SizedBox(width: 8),
                    
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _deleteProduct(product),
                        icon: const Icon(Icons.delete, size: 14, color: Colors.red),
                        label: const Text('Delete', style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          side: const BorderSide(color: Colors.red),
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

  Widget _buildStoreCard(StoreDirectoryInfo store, int index) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Colors.blue.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Store banner image
          Stack(
            children: [
              Container(
                height: 150,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(11),
                  ),
                  image: store.bannerUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(store.bannerUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: store.bannerUrl.isEmpty ? Colors.grey[200] : null,
                ),
                child: store.bannerUrl.isEmpty
                    ? const Icon(Icons.store, size: 40, color: Colors.grey)
                    : null,
              ),
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.store, size: 12, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        'Store',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Rating indicator
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, size: 12, color: Colors.white),
                      const SizedBox(width: 2),
                      Text(
                        store.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Store name
                Text(
                  store.storeName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 4),
                
                // Store description
                Text(
                  store.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 8),
                
                // Store category and type
                Row(
                  children: [
                    // Category chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        store.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.blue,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Type chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.category, size: 10, color: Colors.orange),
                          const SizedBox(width: 2),
                          Text(
                            store.type,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.orange[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                // Store address
                Row(
                  children: [
                    Icon(Icons.location_on, size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        store.address,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[600],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 4),
                
                // Store contact
                Row(
                  children: [
                    Icon(Icons.phone, size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      store.contact,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 4),
                
                // Store hours
                Row(
                  children: [
                    Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      store.openHours,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Store stats
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            store.productCount.toString(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.blue,
                            ),
                          ),
                          Text(
                            'Products',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 30,
                      color: Colors.grey[300],
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Icon(
                            store.deliveryAvailable ? Icons.check_circle : Icons.cancel,
                            size: 16,
                            color: store.deliveryAvailable ? Colors.green : Colors.red,
                          ),
                          Text(
                            'Delivery',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 30,
                      color: Colors.grey[300],
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Icon(
                            store.pickupAvailable ? Icons.check_circle : Icons.cancel,
                            size: 16,
                            color: store.pickupAvailable ? Colors.green : Colors.red,
                          ),
                          Text(
                            'Pickup',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _showStoresView 
          ? null 
          : FloatingActionButton.extended(
              onPressed: _addNewProduct,
              icon: const Icon(Icons.add),
              label: const Text('Add Product'),
              backgroundColor: Colors.blue,
            ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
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
                    Text(
                      _showStoresView 
                          ? 'All Stores (${_filteredStores.length})' 
                          : 'All Products (${_filteredProducts.length})',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _showStoresView 
                          ? 'Browse all stores in the directory' 
                          : 'Manage all products in your store',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () {
                        if (_showStoresView) {
                          _loadAllStores();
                        } else {
                          _initializeProducts();
                        }
                      },
                      tooltip: 'Refresh',
                    ),
                    Chip(
                      label: Text(
                        _showStoresView 
                            ? '${_allStores.length} Stores' 
                            : '${_allProducts.length} Items'
                      ),
                      backgroundColor: _showStoresView ? Colors.green[50] : Colors.blue[50],
                    ),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // First load message
            if (_isFirstLoad && !_showStoresView)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color.fromARGB(255, 140, 163, 141)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green[600]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Welcome! ${_allProducts.length} products have been created for you (including store directory products).',
                        style: TextStyle(color: Colors.green[800]),
                      ),
                    ),
                  ],
                ),
              ),
            
            // Search and filter
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) => setState(() => _searchQuery = value),
                        decoration: InputDecoration(
                          hintText: _showStoresView 
                              ? 'Search stores by name, category, or address...' 
                              : 'Search products by name, category, store, or description...',
                          prefixIcon: const Icon(Icons.search),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Category filter
                    Container(
                      width: 200,
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _showStoresView ? _selectedStoreCategory : _selectedCategory,
                        onChanged: (value) {
                          setState(() {
                            if (_showStoresView) {
                              _selectedStoreCategory = value!;
                            } else {
                              _selectedCategory = value!;
                            }
                          });
                        },
                        items: (_showStoresView 
                            ? _storeCategories.map((cat) => cat['name'] as String).toList()
                            : _productCategories
                        ).map((category) {
                          return DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Store categories quick filter
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _storeCategories.length,
                itemBuilder: (context, index) {
                  final category = _storeCategories[index];
                  final isSelected = _showStoresView 
                      ? _selectedStoreCategory == category['name']
                      : _selectedCategory == category['name'];
                  final isStoreCategory = category['name'] == 'All Stores';
                  
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isStoreCategory) {
                          // Toggle between stores view and products view
                          _showStoresView = !_showStoresView;
                          if (_showStoresView) {
                            _selectedStoreCategory = 'All Stores';
                            _loadAllStores();
                          } else {
                            _selectedCategory = 'All';
                          }
                        } else {
                          if (_showStoresView) {
                            _selectedStoreCategory = isSelected ? 'All Stores' : category['name'];
                          } else {
                            _selectedCategory = isSelected ? 'All' : category['name'];
                          }
                        }
                      });
                    },
                    child: Container(
                      width: 100,
                      margin: EdgeInsets.only(
                        right: index < _storeCategories.length - 1 ? 12 : 0,
                        left: index == 0 ? 0 : 12,
                      ),
                      child: Card(
                        color: isSelected ? category['color'] : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected ? category['color'] : Colors.grey.shade200,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              category['icon'],
                              color: isSelected ? Colors.white : category['color'],
                              size: 24,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              category['name'],
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? Colors.white : Colors.grey[800],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _showStoresView 
                                  ? '${_allStores.where((s) => _selectedStoreCategory == 'All Stores' ? true : s.category == category['name']).length}'
                                  : '${_allProducts.where((p) => _selectedCategory == 'All' ? true : p.category == category['name']).length}',
                              style: TextStyle(
                                fontSize: 10,
                                color: isSelected ? Colors.white.withOpacity(0.9) : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Stats cards - Different stats for stores vs products
            if (_showStoresView)
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 4,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 2.5,
                children: [
                  _buildStatCard(
                    'Total Stores',
                    '${_allStores.length}',
                    Icons.store,
                    Colors.blue,
                  ),
                  _buildStatCard(
                    'Featured Stores',
                    '${_allStores.where((s) => s.featured).length}',
                    Icons.star,
                    Colors.amber,
                  ),
                  _buildStatCard(
                    'Grocery Stores',
                    '${_allStores.where((s) => s.category == 'Grocery').length}',
                    Icons.shopping_cart,
                    Colors.green,
                  ),
                  _buildStatCard(
                    'Food Stores',
                    '${_allStores.where((s) => s.category.contains('Food') || s.category.contains('Restaurant')).length}',
                    Icons.restaurant,
                    Colors.orange,
                  ),
                  _buildStatCard(
                    'Delivery Available',
                    '${_allStores.where((s) => s.deliveryAvailable).length}',
                    Icons.delivery_dining,
                    Colors.green,
                  ),
                  _buildStatCard(
                    'Pickup Available',
                    '${_allStores.where((s) => s.pickupAvailable).length}',
                    Icons.storefront,
                    Colors.blue,
                  ),
                  _buildStatCard(
                    '24/7 Stores',
                    '${_allStores.where((s) => s.openHours.contains('24/7')).length}',
                    Icons.access_time,
                    Colors.purple,
                  ),
                  _buildStatCard(
                    'Average Rating',
                    _allStores.isEmpty 
                        ? '0.0'
                        : '${(_allStores.map((s) => s.rating).fold(0.0, (sum, rating) => sum + rating) / _allStores.length).toStringAsFixed(1)}',
                    Icons.star,
                    Colors.amber,
                  ),
                ],
              )
            else
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 4,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 2.5,
                children: [
                  _buildStatCard(
                    'Total Products',
                    '${_allProducts.length}',
                    Icons.shopping_bag,
                    Colors.blue,
                  ),
                  _buildStatCard(
                    'In Stock',
                    '${_allProducts.where((p) => p.stock > 0).length}',
                    Icons.check_circle,
                    Colors.green,
                  ),
                  _buildStatCard(
                    'Out of Stock',
                    '${_allProducts.where((p) => p.stock <= 0).length}',
                    Icons.cancel,
                    Colors.red,
                  ),
                  _buildStatCard(
                    'Directory Stores',
                    '${_allProducts.where((p) => p.source == 'directory').length}',
                    Icons.store,
                    Colors.orange,
                  ),
                  _buildStatCard(
                    'Food & Delicacies',
                    '${_allProducts.where((p) => p.category.contains('Food') || p.category.contains('Delicacies')).length}',
                    Icons.restaurant,
                    Colors.orange,
                  ),
                  _buildStatCard(
                    'Handicrafts',
                    '${_allProducts.where((p) => p.category.contains('Handicrafts')).length}',
                    Icons.handyman,
                    Colors.purple,
                  ),
                  _buildStatCard(
                    'Seafood',
                    '${_allProducts.where((p) => p.category.contains('Seafood')).length}',
                    Icons.set_meal,
                    Colors.teal,
                  ),
                  _buildStatCard(
                    'Average Rating',
                    _allProducts.where((p) => (p.rating ?? 0) > 0).isEmpty 
                        ? '0.0'
                        : '${(_allProducts.where((p) => (p.rating ?? 0) > 0).map((p) => p.rating ?? 0).fold(0.0, (sum, rating) => sum + rating) / _allProducts.where((p) => (p.rating ?? 0) > 0).length).toStringAsFixed(1)}',
                    Icons.star,
                    Colors.amber,
                  ),
                ],
              ),
            
            const SizedBox(height: 24),
            
            // Loading indicator
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(60),
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Loading from Firebase...'),
                    ],
                  ),
                ),
              )
            else if (_showStoresView && _filteredStores.isEmpty)
              // Empty state for stores
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.store_mall_directory,
                      size: 64,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No stores found',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Try a different search or add stores to the directory',
                      style: TextStyle(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              )
            else if (!_showStoresView && _filteredProducts.isEmpty)
              // Empty state for products
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory,
                      size: 64,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No products found',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Try a different search or add new products',
                      style: TextStyle(
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _addNewProduct,
                      child: const Text('Add Your First Product'),
                    ),
                  ],
                ),
              )
            else if (_showStoresView)
              // Stores grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.85,
                ),
                itemCount: _filteredStores.length,
                itemBuilder: (context, index) {
                  final store = _filteredStores[index];
                  return _buildStoreCard(store, index);
                },
              )
            else
              // Products grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.75,
                ),
                itemCount: _filteredProducts.length,
                itemBuilder: (context, index) {
                  final product = _filteredProducts[index];
                  return _buildProductCard(product, index);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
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
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}