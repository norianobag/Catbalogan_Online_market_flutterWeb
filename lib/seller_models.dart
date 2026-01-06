import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// Professional color palette for Seller
class SellerAppColors {
  static const Color primaryColor = Color(0xFF1E3A8A);
  static const Color secondaryColor = Color(0xFF3B82F6);
  static const Color accentColor = Color(0xFF10B981);
  static const Color backgroundColor = Color(0xFFF8FAFC);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color borderColor = Color(0xFFE5E7EB);
  static const Color successColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color infoColor = Color(0xFF3B82F6);
  static const Color dangerColor = Color(0xFFEF4444);
}

// Data models for Seller Layout
class SalesData {
  final String day;
  final double amount;

  SalesData(this.day, this.amount);
}

class ProductSalesData {
  final String name;
  final int sales;
  final double revenue;

  ProductSalesData(this.name, this.sales, this.revenue);
}

class CategoryData {
  final String category;
  final double percentage;
  final Color color;

  CategoryData(this.category, this.percentage, this.color);
}

// Firestore Product Model - UPDATED
class SellerProduct {
  final String id;
  final String name;
  final String description;
  final String category;
  final double price;
  int stock;
  String status;
  final String imageUrl;
  final String sellerId;
  final String storeId;
  final String storeName;
  final bool isInStock;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double rating;
  final int reviewCount;
  final bool availableForPickup;
  final bool availableForDelivery;

  SellerProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.stock,
    required this.status,
    required this.imageUrl,
    required this.sellerId,
    required this.storeId,
    required this.storeName,
    required this.isInStock,
    required this.createdAt,
    required this.updatedAt,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.availableForPickup = true,
    this.availableForDelivery = true,
  });

  factory SellerProduct.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    
    // Convert timestamps safely
    Timestamp? createdAtTimestamp = data['createdAt'];
    Timestamp? updatedAtTimestamp = data['updatedAt'];
    
    DateTime createdAt = DateTime.now();
    DateTime updatedAt = DateTime.now();
    
    if (createdAtTimestamp != null) {
      createdAt = createdAtTimestamp.toDate();
    }
    
    if (updatedAtTimestamp != null) {
      updatedAt = updatedAtTimestamp.toDate();
    }
    
    // Parse price safely
    double price = 0.0;
    if (data['price'] != null) {
      if (data['price'] is int) {
        price = (data['price'] as int).toDouble();
      } else if (data['price'] is double) {
        price = data['price'] as double;
      } else if (data['price'] is String) {
        price = double.tryParse(data['price']) ?? 0.0;
      }
    }
    
    // Parse stock safely
    int stock = 0;
    if (data['stock'] != null) {
      if (data['stock'] is int) {
        stock = data['stock'] as int;
      } else if (data['stock'] is String) {
        stock = int.tryParse(data['stock']) ?? 0;
      }
    }
    
    // Parse rating and reviewCount
    double rating = 0.0;
    if (data['rating'] != null) {
      if (data['rating'] is int) {
        rating = (data['rating'] as int).toDouble();
      } else if (data['rating'] is double) {
        rating = data['rating'] as double;
      }
    }
    
    int reviewCount = 0;
    if (data['reviewCount'] != null) {
      if (data['reviewCount'] is int) {
        reviewCount = data['reviewCount'] as int;
      } else if (data['reviewCount'] is String) {
        reviewCount = int.tryParse(data['reviewCount']) ?? 0;
      }
    }
    
    return SellerProduct(
      id: doc.id,
      name: data['name']?.toString() ?? 'Unnamed Product',
      description: data['description']?.toString() ?? '',
      category: data['category']?.toString() ?? 'Uncategorized',
      price: price,
      stock: stock,
      status: data['status']?.toString() ?? 'Active',
      imageUrl: data['imageUrl']?.toString() ?? '',
      sellerId: data['sellerId']?.toString() ?? '',
      storeId: data['storeId']?.toString() ?? '',
      storeName: data['storeName']?.toString() ?? '',
      isInStock: data['isInStock'] as bool? ?? (stock > 0),
      createdAt: createdAt,
      updatedAt: updatedAt,
      rating: rating,
      reviewCount: reviewCount,
      availableForPickup: data['availableForPickup'] as bool? ?? true,
      availableForDelivery: data['availableForDelivery'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'stock': stock,
      'status': status,
      'imageUrl': imageUrl,
      'sellerId': sellerId,
      'storeId': storeId,
      'storeName': storeName,
      'isInStock': isInStock,
      'rating': rating,
      'reviewCount': reviewCount,
      'availableForPickup': availableForPickup,
      'availableForDelivery': availableForDelivery,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

// Firestore Order Model - KEEP EXISTING CODE (no changes needed)
class SellerOrder {
  final String id;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String shippingAddress;
  final double amount;
  final double shippingFee;
  final double tax;
  final double totalAmount;
  final String status;
  final String paymentMethod;
  final String paymentStatus;
  final List<OrderItem> items;
  final Timestamp orderDate;
  final Timestamp? deliveryDate;
  final String notes;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  SellerOrder({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.shippingAddress,
    required this.amount,
    required this.shippingFee,
    required this.tax,
    required this.totalAmount,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.items,
    required this.orderDate,
    this.deliveryDate,
    required this.notes,
    required this.createdAt,
    required this.updatedAt, required String orderId, required String shippingAddressString, required double subtotal, Timestamp? deliveredAt, String? customerNotes, required String parentOrderId,
  });

  factory SellerOrder.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    List<OrderItem> items = [];
    if (data['items'] != null) {
      items = (data['items'] as List).map((item) {
        return OrderItem.fromMap(item);
      }).toList();
    }

    return SellerOrder(
      id: doc.id,
      orderNumber: data['orderNumber'] ?? '',
      customerId: data['customerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerEmail: data['customerEmail'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      shippingAddress: data['shippingAddress'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      shippingFee: (data['shippingFee'] ?? 0).toDouble(),
      tax: (data['tax'] ?? 0).toDouble(),
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      status: data['status'] ?? 'Pending',
      paymentMethod: data['paymentMethod'] ?? '',
      paymentStatus: data['paymentStatus'] ?? 'Pending',
      items: items,
      orderDate: data['orderDate'] ?? Timestamp.now(),
      deliveryDate: data['deliveryDate'],
      notes: data['notes'] ?? '',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(), orderId: '', shippingAddressString: '', subtotal: 0.0, parentOrderId: '',
    );
  }

  get orderId => null;

  String? get shippingAddressString => null;

  get subtotal => null;

  get customerNotes => null;

  DateTime? get deliveredAt => null;

  get parentOrderId => null;
}

class OrderItem {
  final String productId;
  final String productName;
  final double price;
  final int quantity;
  final double subtotal;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    required this.subtotal, String? imageUrl,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      quantity: map['quantity'] ?? 0,
      subtotal: (map['subtotal'] ?? 0).toDouble(),
    );
  }

  get imageUrl => null;

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'price': price,
      'quantity': quantity,
      'subtotal': subtotal,
    };
  }
}

// Store Information Model - ADD NEW FIELDS
class StoreInfo {
  final String id;
  final String sellerId;
  final String storeName;
  final String description;
  final String category;
  final String contactNumber;
  final String email;
  final String address;
  final String businessType;
  final String sinceYear;
  final String logoUrl;
  final String bannerUrl;
  final List<String> paymentMethods;
  final Map<String, dynamic> shippingSettings;
  final Map<String, dynamic> notificationSettings;
  final bool isActive;
  final double rating;
  final int totalSales;
  final Timestamp createdAt;
  final Timestamp updatedAt;
  final int totalProducts; // Added new field
  final int totalOrders; // Added new field
  final double monthlyRevenue; // Added new field
  final List<String> productCategories; // Added new field

  StoreInfo({
    required this.id,
    required this.sellerId,
    required this.storeName,
    required this.description,
    required this.category,
    required this.contactNumber,
    required this.email,
    required this.address,
    required this.businessType,
    required this.sinceYear,
    required this.logoUrl,
    required this.bannerUrl,
    required this.paymentMethods,
    required this.shippingSettings,
    required this.notificationSettings,
    required this.isActive,
    required this.rating,
    required this.totalSales,
    required this.createdAt,
    required this.updatedAt,
    this.totalProducts = 0,
    this.totalOrders = 0,
    this.monthlyRevenue = 0.0,
    this.productCategories = const [],
  });

  factory StoreInfo.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return StoreInfo(
      id: doc.id,
      sellerId: data['sellerId'] ?? '',
      storeName: data['storeName'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      contactNumber: data['contactNumber'] ?? '',
      email: data['email'] ?? '',
      address: data['address'] ?? '',
      businessType: data['businessType'] ?? 'General',
      sinceYear: data['sinceYear'] ?? '2024',
      logoUrl: data['logoUrl'] ?? '',
      bannerUrl: data['bannerUrl'] ?? '',
      paymentMethods: List<String>.from(data['paymentMethods'] ?? []),
      shippingSettings: Map<String, dynamic>.from(data['shippingSettings'] ?? {}),
      notificationSettings: Map<String, dynamic>.from(data['notificationSettings'] ?? {}),
      isActive: data['isActive'] ?? true,
      rating: (data['rating'] ?? 0).toDouble(),
      totalSales: data['totalSales'] ?? 0,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
      totalProducts: data['totalProducts'] ?? 0,
      totalOrders: data['totalOrders'] ?? 0,
      monthlyRevenue: (data['monthlyRevenue'] ?? 0).toDouble(),
      productCategories: List<String>.from(data['productCategories'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sellerId': sellerId,
      'storeName': storeName,
      'description': description,
      'category': category,
      'contactNumber': contactNumber,
      'email': email,
      'address': address,
      'businessType': businessType,
      'sinceYear': sinceYear,
      'logoUrl': logoUrl,
      'bannerUrl': bannerUrl,
      'paymentMethods': paymentMethods,
      'shippingSettings': shippingSettings,
      'notificationSettings': notificationSettings,
      'isActive': isActive,
      'rating': rating,
      'totalSales': totalSales,
      'totalProducts': totalProducts,
      'totalOrders': totalOrders,
      'monthlyRevenue': monthlyRevenue,
      'productCategories': productCategories,
      'updatedAt': Timestamp.now(),
    };
  }
}