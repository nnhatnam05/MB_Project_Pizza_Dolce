import 'package:flutter/material.dart';
import '../orders/order_api.dart';
import '../orders/order_models.dart';
import '../widgets/home_header.dart';
import '../widgets/home_footer.dart';
import 'order_detail_page.dart';
import 'detail_delivery_page.dart';
import '../complaints/complaint_start_page.dart';
import 'package:intl/intl.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({super.key});

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  List<OrderResponseDTO> _orders = [];
  List<OrderResponseDTO> _filteredOrders = [];
  bool _loading = true;
  int _currentIndex = 1; // Orders tab
  String _statusFilter = 'ALL';
  final Set<int> _expandedOrderIds = {};
  DateTime? _lastUpdatedAt;
  
  // Currency formatter (align with other pages)
  final NumberFormat _usd = NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 2);
  
  // Filter counts
  Map<String, int> _filterCounts = {
    'ALL': 0,
    'WAITING_PAYMENT': 0,
    'DELIVERING_GROUP': 0,
    'REJECTED': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _loading = true;
    });
    
    try {
      final orders = await OrderApi().myOrders();
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _loading = false;
        _lastUpdatedAt = DateTime.now();
      });
      _applyFilter();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load orders: $e')),
      );
    }
  }

  void _applyFilter() {
    List<OrderResponseDTO> filtered = [];
    
    switch (_statusFilter) {
      case 'ALL':
        filtered = List.from(_orders);
        break;
      case 'WAITING_PAYMENT':
        filtered = _orders.where((order) => 
          order.status.toUpperCase() == 'WAITING_PAYMENT'
        ).toList();
        break;
      case 'DELIVERING_GROUP':
        filtered = _orders.where((order) => 
          order.deliveryStatus == 'PREPARING' || 
          order.deliveryStatus == 'WAITING_FOR_SHIPPER' || 
          order.deliveryStatus == 'DELIVERING'
        ).toList();
        break;
      case 'REJECTED':
        filtered = _orders.where((order) => 
          order.deliveryStatus == 'CANCELED' || 
          order.status.toUpperCase() == 'CANCELLED'
        ).toList();
        break;
    }
    
    // Sort by latest creation time (use DateTime(0) instead of now for stability)
    filtered.sort((a, b) => (b.createdAt ?? DateTime(0))
        .compareTo(a.createdAt ?? DateTime(0)));
    
    // Prioritize in-progress orders for "ALL" filter
    if (_statusFilter == 'ALL') {
      final inProgress = filtered.where((o) => _isInProgress(o)).toList();
      final others = filtered.where((o) => !_isInProgress(o)).toList();
      filtered = [...inProgress, ...others];
    }
    
    // Update filter counts
    _filterCounts = {
      'ALL': _orders.length,
      'WAITING_PAYMENT': _orders.where((o) => o.status.toUpperCase() == 'WAITING_PAYMENT').length,
      'DELIVERING_GROUP': _orders.where((o) => 
        o.deliveryStatus == 'PREPARING' || 
        o.deliveryStatus == 'WAITING_FOR_SHIPPER' || 
        o.deliveryStatus == 'DELIVERING'
      ).length,
      'REJECTED': _orders.where((o) => 
        o.deliveryStatus == 'CANCELED' || 
        o.status.toUpperCase() == 'CANCELLED'
      ).length,
    };
    
    setState(() {
      _filteredOrders = filtered;
    });
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    
    switch (index) {
      case 0: // Home
        Navigator.of(context).pushReplacementNamed('/home');
        break;
      case 1: // Orders - already here
        break;
      case 2: // Chat
        Navigator.of(context).pushNamed('/chat');
        break;
      case 3: // Voucher
        Navigator.of(context).pushReplacementNamed('/vouchers');
        break;
      case 4: // Profile
        Navigator.of(context).pushReplacementNamed('/profile');
        break;
    }
  }

  String _orderStatusText(String? status) {
    final deliveryStatus = status?.toUpperCase();
    switch (deliveryStatus) {
      case 'WAITING_PAYMENT':
        return 'Waiting for payment';
      case 'PAID':
        return 'Paid';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'PREPARING':
        return 'Preparing';
      case 'WAITING_FOR_SHIPPER':
        return 'Waiting for shipper';
      case 'DELIVERING':
        return 'Delivering';
      case 'COMPLETED':
        return 'Completed';
      case 'CANCELLED':
      case 'REJECTED':
        return 'Cancelled';
      default:
        return status ?? 'Unknown';
    }
  }

  Color _orderStatusColor(String? status) {
    final deliveryStatus = status?.toUpperCase();
    switch (deliveryStatus) {
      case 'WAITING_PAYMENT':
        return Colors.orange;
      case 'PAID':
        return Colors.blue;
      case 'CONFIRMED':
        return Colors.indigo;
      case 'PREPARING':
        return Colors.blue;
      case 'WAITING_FOR_SHIPPER':
        return Colors.blue;
      case 'DELIVERING':
        return Colors.purple;
      case 'COMPLETED':
        return Colors.green;
      case 'CANCELLED':
      case 'REJECTED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _timeAgoShort(DateTime? t) {
    if (t == null) return '—';
    final s = DateTime.now().difference(t).inSeconds;
    if (s < 60) return '$s seconds ago';
    final m = (s / 60).floor();
    if (m < 60) return '$m minutes ago';
    final h = (m / 60).floor();
    return '$h hours ago';
  }

  bool _isInProgress(OrderResponseDTO order) {
    final ds = (order.deliveryStatus ?? '').toUpperCase();
    return ds == 'PREPARING' || ds == 'WAITING_FOR_SHIPPER' || ds == 'DELIVERING';
  }

  String _getCTAText(OrderResponseDTO order) {
    final status = order.status.toUpperCase();
    // final deliveryStatus = (order.deliveryStatus ?? '').toUpperCase();
    
    if (status == 'WAITING_PAYMENT') return 'Pay now';
    if (_isInProgress(order)) return 'Track';
    if (status == 'COMPLETED') return 'Re-order';
    return 'View details';
  }

  void _handleOrderClick(OrderResponseDTO order) {
    if (_isInProgress(order)) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => DetailDeliveryPage(orderId: order.id),
        ),
      );
      return;
    }
    // Allow complaint button for delivered within 1 hour
    final ds = (order.deliveryStatus ?? '').toUpperCase();
    if (ds == 'DELIVERED' || ds == 'COMPLETED') {
      // Mobile model does not have deliveredAt/completedAt yet; use createdAt to enable the button within 60 minutes after placing order
      final deliveredAt = order.createdAt;
      if (deliveredAt != null && DateTime.now().difference(deliveredAt).inMinutes <= 60) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => ComplaintStartPage(orderId: order.id)));
        return;
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => OrderDetailPage(orderId: order.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const HomeHeader(
        title: 'Order history',
        showBackButton: false,
      ),
      body: Column(
        children: [
          // Filter tabs
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                // Filter buttons with badges
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterButton('All', 'ALL', _filterCounts['ALL'] ?? 0),
                      const SizedBox(width: 8),
                      _buildFilterButton('Waiting payment', 'WAITING_PAYMENT', _filterCounts['WAITING_PAYMENT'] ?? 0),
                      const SizedBox(width: 8),
                      _buildFilterButton('Delivering', 'DELIVERING_GROUP', _filterCounts['DELIVERING_GROUP'] ?? 0),
                      const SizedBox(width: 8),
                      _buildFilterButton('Cancelled', 'REJECTED', _filterCounts['REJECTED'] ?? 0),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Refresh button with timestamp
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _loadOrders,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Refresh'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.primary,
                          side: BorderSide(color: scheme.primary),
                          minimumSize: const Size(44, 44),
                        ),
                      ),
                    ),
                    if (_lastUpdatedAt != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        'Updated ${_timeAgoShort(_lastUpdatedAt)}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Orders list
          Expanded(
            child: _loading
                ? _buildSkeletonList()
                : _filteredOrders.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No orders',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (_statusFilter != 'ALL')
                              Text(
                                'for the selected status.',
                                style: TextStyle(
                                  color: Colors.grey[500],
                                ),
                              ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadOrders,
                        child: ListView.builder(
                          key: const PageStorageKey('order_history_list'),
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80), // extra bottom for footer
                          itemCount: _filteredOrders.length,
                          itemBuilder: (context, index) {
                            final order = _filteredOrders[index];
                            return _buildOrderCard(order, scheme);
                          },
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: HomeFooter(
        currentIndex: _currentIndex,
        onTabTapped: _onTabTapped,
      ),
    );
  }

  Widget _buildSkeletonList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) => Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(width: 120, height: 16, color: Colors.grey[300]),
                  Container(width: 80, height: 24, color: Colors.grey[300]),
                ],
              ),
              const SizedBox(height: 12),
              Container(width: 200, height: 14, color: Colors.grey[300]),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(width: 100, height: 16, color: Colors.grey[300]),
                  Container(width: 100, height: 32, color: Colors.grey[300]),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterButton(String label, String filter, int count) {
    final isActive = _statusFilter == filter;
    final scheme = Theme.of(context).colorScheme;
    
    return Semantics(
      label: 'Filter by: $label ($count orders)',
      button: true,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _statusFilter = filter;
          });
          _applyFilter();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isActive ? scheme.primary : Colors.grey[300]!,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.grey[700],
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isActive ? Colors.white.withValues(alpha: 0.2) : scheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    count.toString(),
                    style: TextStyle(
                      color: isActive ? Colors.white : Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(OrderResponseDTO order, ColorScheme scheme) {
    final bool isExpanded = _expandedOrderIds.contains(order.id);
    final bool inProgress = _isInProgress(order);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: inProgress ? scheme.primaryContainer.withValues(alpha: 0.1) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: inProgress ? BorderSide(color: scheme.primary, width: 1.5) : BorderSide(color: Colors.grey[300]!)
      ),
      child: InkWell(
        onTap: () => _handleOrderClick(order),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Order header - compact 2 lines
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (inProgress) Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Icon(Icons.local_shipping, size: 16, color: scheme.primary),
                        ),
                        Expanded(
                          child: Text(
                            'Order #${order.orderNumber ?? order.id}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: inProgress ? scheme.primary : null,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: _orderStatusColor(order.deliveryStatus ?? order.status),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _orderStatusText(order.deliveryStatus ?? order.status),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        label: isExpanded ? 'Collapse details' : 'Expand for more details',
                        button: true,
                        child: IconButton(
                          onPressed: () {
                            setState(() {
                              if (_expandedOrderIds.contains(order.id)) {
                                _expandedOrderIds.remove(order.id);
                              } else {
                                _expandedOrderIds.add(order.id);
                              }
                            });
                          },
                          icon: Icon(isExpanded ? Icons.expand_less : Icons.expand_more),
                          tooltip: isExpanded ? 'Collapse' : 'Expand',
                          style: IconButton.styleFrom(
                            minimumSize: const Size(44, 44),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Order date and total - compact line
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Placed at ${_formatDate(order.createdAt)}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    _usd.format(order.totalPrice),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ),
              // Details are shown only when expanded
              if (isExpanded) ...[
                const SizedBox(height: 12),
                if (order.deliveryAddress != null && order.deliveryAddress!.isNotEmpty) ...[
                  _buildInfoRow('Recipient:', order.recipientName ?? 'N/A'),
                  _buildInfoRow('Phone:', order.recipientPhone ?? 'N/A'),
                  _buildInfoRow('Address:', order.deliveryAddress!),
                  const SizedBox(height: 8),
                ],
                if (order.foodList != null && order.foodList!.isNotEmpty) ...[
                  const Text(
                    'Items:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...order.foodList!.take(3).map((item) => Padding(
                        padding: const EdgeInsets.only(left: 8, bottom: 2),
                        child: Text(
                          '• ${item.name} x${item.quantity ?? 1}',
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 12,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )),
                  if (order.foodList!.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        '• ... and ${order.foodList!.length - 3} more items',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ],
              // Order footer with dynamic CTA
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (((order.deliveryStatus ?? '').toUpperCase() == 'DELIVERED' || order.status.toUpperCase() == 'COMPLETED')
                      && order.createdAt != null
                      && DateTime.now().difference(order.createdAt!).inMinutes <= 60)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ComplaintStartPage(orderId: order.id))),
                        child: const Text('Complaint/Refund'),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _getCTAText(order),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey[800],
                fontSize: 13,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
} 