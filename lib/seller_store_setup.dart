import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'seller_models.dart';

class SellerStoreSetup extends StatefulWidget {
  final String sellerId;
  final StoreInfo storeInfo;
  final VoidCallback onStoreUpdated;

  const SellerStoreSetup({
    super.key,
    required this.sellerId,
    required this.storeInfo,
    required this.onStoreUpdated,
  });

  @override
  State<SellerStoreSetup> createState() => _SellerStoreSetupState();
}

class _SellerStoreSetupState extends State<SellerStoreSetup> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _imagePicker = ImagePicker();
  
  final TextEditingController _storeNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _contactNumberController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _businessTypeController = TextEditingController();
  final TextEditingController _sinceYearController = TextEditingController();
  
  File? _logoImage;
  File? _bannerImage;
  
  List<String> _paymentMethods = [];
  final TextEditingController _newPaymentMethodController = TextEditingController();
  
  Map<String, dynamic> _shippingSettings = {};
  Map<String, dynamic> _notificationSettings = {};
  
  bool _isSaving = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStoreData();
  }

  void _loadStoreData() {
    setState(() {
      _storeNameController.text = widget.storeInfo.storeName;
      _descriptionController.text = widget.storeInfo.description;
      _categoryController.text = widget.storeInfo.category;
      _contactNumberController.text = widget.storeInfo.contactNumber;
      _emailController.text = widget.storeInfo.email;
      _addressController.text = widget.storeInfo.address;
      _businessTypeController.text = widget.storeInfo.businessType;
      _sinceYearController.text = widget.storeInfo.sinceYear;
      _paymentMethods = widget.storeInfo.paymentMethods;
      _shippingSettings = widget.storeInfo.shippingSettings;
      _notificationSettings = widget.storeInfo.notificationSettings;
      _isLoading = false;
    });
  }

  Future<void> _pickImage(bool isLogo) async {
    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
    );
    
    if (pickedFile != null) {
      setState(() {
        if (isLogo) {
          _logoImage = File(pickedFile.path);
        } else {
          _bannerImage = File(pickedFile.path);
        }
      });
    }
  }

  void _addPaymentMethod() {
    final method = _newPaymentMethodController.text.trim();
    if (method.isNotEmpty && !_paymentMethods.contains(method)) {
      setState(() {
        _paymentMethods.add(method);
        _newPaymentMethodController.clear();
      });
    }
  }

  void _removePaymentMethod(String method) {
    setState(() {
      _paymentMethods.remove(method);
    });
  }

  Future<void> _saveStoreInfo() async {
    if (_storeNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Store name is required'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      // TODO: Upload images to Firebase Storage if selected
      // final logoUrl = _logoImage != null ? await _uploadImage(_logoImage!) : widget.storeInfo.logoUrl;
      // final bannerUrl = _bannerImage != null ? await _uploadImage(_bannerImage!) : widget.storeInfo.bannerUrl;

      final updatedData = {
        'storeName': _storeNameController.text,
        'description': _descriptionController.text,
        'category': _categoryController.text,
        'contactNumber': _contactNumberController.text,
        'email': _emailController.text,
        'address': _addressController.text,
        'businessType': _businessTypeController.text,
        'sinceYear': _sinceYearController.text,
        'paymentMethods': _paymentMethods,
        'shippingSettings': _shippingSettings,
        'notificationSettings': _notificationSettings,
        'updatedAt': Timestamp.now(),
      };

      await _firestore.collection('stores').doc(widget.storeInfo.id).update(updatedData);

      widget.onStoreUpdated();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Store information updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating store: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSaving = false);
    }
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
            'Store Setup',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: SellerAppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Customize your store appearance and settings',
            style: TextStyle(
              fontSize: 16,
              color: SellerAppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          
          // Store Information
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
                  'Store Information',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SellerAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 24),
                
                // Logo Upload
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Store Logo',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: SellerAppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pickImage(true),
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: SellerAppColors.backgroundColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: SellerAppColors.borderColor,
                          ),
                        ),
                        child: _logoImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  _logoImage!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : widget.storeInfo.logoUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      widget.storeInfo.logoUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add_photo_alternate,
                                    color: SellerAppColors.textSecondary,
                                  ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Banner Upload
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Store Banner',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: SellerAppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => _pickImage(false),
                      child: Container(
                        width: double.infinity,
                        height: 150,
                        decoration: BoxDecoration(
                          color: SellerAppColors.backgroundColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: SellerAppColors.borderColor,
                          ),
                        ),
                        child: _bannerImage != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  _bannerImage!,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : widget.storeInfo.bannerUrl.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      widget.storeInfo.bannerUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add_photo_alternate,
                                    color: SellerAppColors.textSecondary,
                                  ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 24),
                
                // Store Name
                TextFormField(
                  controller: _storeNameController,
                  decoration: const InputDecoration(
                    labelText: 'Store Name *',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Description
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Store Description',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                
                // Category
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Contact Information
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _contactNumberController,
                        decoration: const InputDecoration(
                          labelText: 'Contact Number',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // Address
                TextFormField(
                  controller: _addressController,
                  decoration: const InputDecoration(
                    labelText: 'Store Address',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                
                // Business Details
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _businessTypeController,
                        decoration: const InputDecoration(
                          labelText: 'Business Type',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _sinceYearController,
                        decoration: const InputDecoration(
                          labelText: 'Since Year',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Payment Methods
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
                  'Payment Methods',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: SellerAppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                
                // Add Payment Method
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newPaymentMethodController,
                        decoration: const InputDecoration(
                          hintText: 'Add new payment method',
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        onSubmitted: (_) => _addPaymentMethod(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _addPaymentMethod,
                      child: const Text('Add'),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Payment Methods List
                if (_paymentMethods.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _paymentMethods.map((method) {
                      return Chip(
                        label: Text(method),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () => _removePaymentMethod(method),
                      );
                    }).toList(),
                  )
                else
                  const Text(
                    'No payment methods added yet',
                    style: TextStyle(
                      color: SellerAppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Save Button
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveStoreInfo,
              style: ElevatedButton.styleFrom(
                backgroundColor: SellerAppColors.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save),
              label: Text(_isSaving ? 'Saving...' : 'Save Changes'),
            ),
          ),
        ],
      ),
    );
  }
}