import 'package:cloud_firestore/cloud_firestore.dart';

class Product {
  String? id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final String sellerId; // Changed from seller name to seller ID
  final String sellerName;
  final double rating;
  final String location;
  final String? storeId;
  final String? storeName;
  final bool isInStock;
  final int stockQuantity;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isActive;
  final double? discountPrice;
  final List<String> tags;
  final int views;
  final int purchases;
  final String status; // active, draft, archived
  final List<String> images;
  final String? brand;
  final String? weight;
  final String? dimensions;
  final String? warranty;

  Product({
    this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.sellerId,
    required this.sellerName,
    this.rating = 0.0,
    required this.location,
    this.storeId,
    this.storeName,
    this.isInStock = true,
    this.stockQuantity = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isActive = true,
    this.discountPrice,
    this.tags = const [],
    this.views = 0,
    this.purchases = 0,
    this.status = 'active',
    this.images = const [],
    this.brand,
    this.weight,
    this.dimensions,
    this.warranty, required String seller, required availableForPickup, required stock, required availableForDelivery, required source, required int reviewCount, required bool isTrending, required bool isPromo, String? storePhone, String? storeType, String? storeHours, required availableForPinullckup,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  // Convert Product to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'category': category,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'rating': rating,
      'location': location,
      'storeId': storeId,
      'storeName': storeName,
      'isInStock': isInStock,
      'stockQuantity': stockQuantity,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'isActive': isActive,
      'discountPrice': discountPrice,
      'tags': tags,
      'views': views,
      'purchases': purchases,
      'status': status,
      'images': images,
      'brand': brand,
      'weight': weight,
      'dimensions': dimensions,
      'warranty': warranty,
    };
  }

  // Create Product from Firestore Document
  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      imageUrl: data['imageUrl'] ?? '',
      category: data['category'] ?? '',
      sellerId: data['sellerId'] ?? '',
      sellerName: data['sellerName'] ?? '',
      rating: (data['rating'] ?? 0.0).toDouble(),
      location: data['location'] ?? '',
      storeId: data['storeId'],
      storeName: data['storeName'],
      isInStock: data['isInStock'] ?? true,
      stockQuantity: data['stockQuantity'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
      isActive: data['isActive'] ?? true,
      discountPrice: data['discountPrice']?.toDouble(),
      tags: List<String>.from(data['tags'] ?? []),
      views: data['views'] ?? 0,
      purchases: data['purchases'] ?? 0,
      status: data['status'] ?? 'active',
      images: List<String>.from(data['images'] ?? []),
      brand: data['brand'],
      weight: data['weight'],
      dimensions: data['dimensions'],
      warranty: data['warranty'], seller: '', availableForPickup: null, stock: null, availableForDelivery: null, source: null, reviewCount: 0, isTrending: false, isPromo: false, storePhone: null, storeType: null, storeHours: null, availableForPinullckup: null
    );
  }

  get stock => null;

  get availableForPickup => null;

  get availableForDelivery => null;

  get source => null;

  get reviewCount => null;

  get storeType => null;

  get storePhone => null;

  get storeHours => null;
}