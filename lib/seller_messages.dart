import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'seller_models.dart';

class SellerMessages extends StatefulWidget {
  final String sellerId;
  final StoreInfo storeInfo;

  const SellerMessages({
    super.key,
    required this.sellerId,
    required this.storeInfo,
  });

  @override
  State<SellerMessages> createState() => _SellerMessagesState();
}

class _SellerMessagesState extends State<SellerMessages> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _messageController = TextEditingController();
  
  List<CustomerMessage> _messages = [];
  List<CustomerMessage> _unreadMessages = [];
  List<String> _customers = [];
  String? _selectedCustomer;
  
  bool _isLoading = true;
  bool _sendingMessage = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    try {
      final messagesQuery = await _firestore
          .collection('messages')
          .where('sellerId', isEqualTo: widget.sellerId)
          .orderBy('timestamp', descending: true)
          .get();

      final messages = messagesQuery.docs
          .map((doc) => CustomerMessage.fromFirestore(doc))
          .toList();

      // Get unique customers
      final customers = <String>{};
      for (var message in messages) {
        customers.add(message.customerName);
      }

      setState(() {
        _messages = messages;
        _unreadMessages = messages.where((msg) => !msg.isRead).toList();
        _customers = customers.toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading messages: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.isEmpty || _selectedCustomer == null) {
      return;
    }

    setState(() => _sendingMessage = true);

    try {
      final message = {
        'sellerId': widget.sellerId,
        'storeName': widget.storeInfo.storeName,
        'customerName': _selectedCustomer,
        'message': _messageController.text,
        'isFromSeller': true,
        'isRead': false,
        'timestamp': Timestamp.now(),
      };

      await _firestore.collection('messages').add(message);

      _messageController.clear();
      _loadMessages(); // Reload messages to show the new one
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message sent successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sending message: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _sendingMessage = false);
    }
  }

  Future<void> _markAsRead(String messageId) async {
    try {
      await _firestore.collection('messages').doc(messageId).update({
        'isRead': true,
      });

      _loadMessages();
    } catch (e) {
      print('Error marking message as read: $e');
    }
  }

  List<CustomerMessage> get _filteredMessages {
    if (_selectedCustomer == null) return _messages;
    return _messages.where((msg) => msg.customerName == _selectedCustomer).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Customers List
        Container(
          width: 300,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              right: BorderSide(color: SellerAppColors.borderColor),
            ),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: SellerAppColors.borderColor),
                  ),
                ),
                child: Row(
                  children: [
                    const Text(
                      'Customers',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: SellerAppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (_unreadMessages.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: SellerAppColors.primaryColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_unreadMessages.length} new',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              
              // Customers List
              Expanded(
                child: ListView(
                  children: [
                    // All Messages
                    ListTile(
                      leading: const Icon(Icons.all_inbox),
                      title: const Text('All Messages'),
                      selected: _selectedCustomer == null,
                      onTap: () => setState(() => _selectedCustomer = null),
                    ),
                    const Divider(),
                    
                    // Customer List
                    ..._customers.map((customer) {
                      final customerMessages = _messages
                          .where((msg) => msg.customerName == customer)
                          .toList();
                      final unreadCount = customerMessages
                          .where((msg) => !msg.isRead)
                          .length;
                      
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: SellerAppColors.primaryColor.withOpacity(0.1),
                          child: Text(
                            customer[0].toUpperCase(),
                            style: TextStyle(
                              color: SellerAppColors.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        title: Text(customer),
                        subtitle: Text(
                          customerMessages.isNotEmpty
                              ? customerMessages.first.message.length > 30
                                  ? '${customerMessages.first.message.substring(0, 30)}...'
                                  : customerMessages.first.message
                              : 'No messages',
                        ),
                        trailing: unreadCount > 0
                            ? Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: SellerAppColors.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    unreadCount > 9 ? '9+' : unreadCount.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              )
                            : null,
                        selected: _selectedCustomer == customer,
                        onTap: () => setState(() => _selectedCustomer = customer),
                      );
                    }).toList(),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Messages Area
        Expanded(
          child: Column(
            children: [
              // Messages Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    bottom: BorderSide(color: SellerAppColors.borderColor),
                  ),
                ),
                child: Row(
                  children: [
                    if (_selectedCustomer != null) ...[
                      CircleAvatar(
                        backgroundColor: SellerAppColors.primaryColor.withOpacity(0.1),
                        child: Text(
                          _selectedCustomer![0].toUpperCase(),
                          style: TextStyle(
                            color: SellerAppColors.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _selectedCustomer!,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: SellerAppColors.textPrimary,
                        ),
                      ),
                    ] else ...[
                      const Icon(Icons.group, color: SellerAppColors.textSecondary),
                      const SizedBox(width: 12),
                      const Text(
                        'All Messages',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: SellerAppColors.textPrimary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              
              // Messages List
              Expanded(
                child: Container(
                  color: SellerAppColors.backgroundColor,
                  child: _filteredMessages.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.message,
                                size: 64,
                                color: SellerAppColors.textSecondary,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No messages',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: SellerAppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Select a customer to view messages',
                                style: TextStyle(
                                  color: SellerAppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.all(20),
                          itemCount: _filteredMessages.length,
                          itemBuilder: (context, index) {
                            final message = _filteredMessages[index];
                            final isFromSeller = message.isFromSeller;
                            
                            // Mark as read if it's not from seller and unread
                            if (!message.isFromSeller && !message.isRead) {
                              _markAsRead(message.id);
                            }
                            
                            return Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (!isFromSeller)
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: SellerAppColors.primaryColor.withOpacity(0.1),
                                      child: Text(
                                        message.customerName[0].toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: SellerAppColors.primaryColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    )
                                  else
                                    const SizedBox(width: 32),
                                  
                                  Expanded(
                                    child: Align(
                                      alignment: isFromSeller
                                          ? Alignment.centerRight
                                          : Alignment.centerLeft,
                                      child: Container(
                                        constraints: BoxConstraints(
                                          maxWidth: MediaQuery.of(context).size.width * 0.6,
                                        ),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: isFromSeller
                                              ? SellerAppColors.primaryColor
                                              : Colors.white,
                                          borderRadius: BorderRadius.circular(12),
                                          border: !isFromSeller
                                              ? Border.all(color: SellerAppColors.borderColor)
                                              : null,
                                          boxShadow: !isFromSeller
                                              ? [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.05),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (!isFromSeller)
                                              Text(
                                                message.customerName,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: SellerAppColors.textSecondary,
                                                ),
                                              ),
                                            const SizedBox(height: 4),
                                            Text(
                                              message.message,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: isFromSeller
                                                    ? Colors.white
                                                    : SellerAppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatTime(message.timestamp.toDate()),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: isFromSeller
                                                    ? Colors.white.withOpacity(0.8)
                                                    : SellerAppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  
                                  if (isFromSeller)
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: SellerAppColors.primaryColor.withOpacity(0.1),
                                      child: Icon(
                                        Icons.store,
                                        size: 16,
                                        color: SellerAppColors.primaryColor,
                                      ),
                                    )
                                  else
                                    const SizedBox(width: 32),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ),
              
              // Message Input
              if (_selectedCustomer != null)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: SellerAppColors.borderColor),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: 'Type your message...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(30),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: SellerAppColors.backgroundColor,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                          ),
                          maxLines: null,
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SellerAppColors.primaryColor,
                        ),
                        child: IconButton(
                          icon: _sendingMessage
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send, color: Colors.white),
                          onPressed: _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(date.year, date.month, date.day);

    if (messageDate == today) {
      return 'Today ${_formatHour(date)}';
    } else if (messageDate == yesterday) {
      return 'Yesterday ${_formatHour(date)}';
    } else {
      return '${date.day}/${date.month}/${date.year} ${_formatHour(date)}';
    }
  }

  String _formatHour(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class CustomerMessage {
  final String id;
  final String sellerId;
  final String storeName;
  final String customerName;
  final String message;
  final bool isFromSeller;
  final bool isRead;
  final Timestamp timestamp;

  CustomerMessage({
    required this.id,
    required this.sellerId,
    required this.storeName,
    required this.customerName,
    required this.message,
    required this.isFromSeller,
    required this.isRead,
    required this.timestamp,
  });

  factory CustomerMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CustomerMessage(
      id: doc.id,
      sellerId: data['sellerId'] ?? '',
      storeName: data['storeName'] ?? '',
      customerName: data['customerName'] ?? '',
      message: data['message'] ?? '',
      isFromSeller: data['isFromSeller'] ?? false,
      isRead: data['isRead'] ?? false,
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }
}