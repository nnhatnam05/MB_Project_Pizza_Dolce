import 'package:flutter/material.dart';
import '../cart/cart_state.dart';
import '../orders/order_api.dart';
import '../orders/order_models.dart';
import 'package:dio/dio.dart';
import '../core/url_utils.dart';
import '../auth/models.dart';
import '../orders/order_detail_page.dart';
import '../orders/payment_page.dart';
import '../utils/validation_utils.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final _noteCtrl = TextEditingController();
  final _voucherCtrl = TextEditingController();
  bool _needInvoice = false;
  AddressSelectionDTO? _address;
  bool _creating = false;
  final _customerApi = CustomerApi();
  final _orderApi = OrderApi();
  String _paymentMethod = 'PAYOS'; // PAYOS | CASH

  // Voucher state
  Map<String, dynamic>? _appliedVoucher;
  double _voucherDiscount = 0.0;
  String _voucherError = '';

  Future<void> _loadDefaultAddress() async {
    try {
      final me = await _customerApi.getMyDetail();
      final addrs = me.addresses ?? [];
      if (addrs.isNotEmpty) {
        final a = addrs.firstWhere((e) => (e.isDefault == true), orElse: () => addrs.first);
        setState(() {
          _address = AddressSelectionDTO(
            addressId: a.id,
            deliveryAddress: a.address,
            recipientName: a.name,
            recipientPhone: a.phoneNumber,
            latitude: a.latitude,
            longitude: a.longitude,
          );
        });
      }
    } catch (_) {}
  }

  Future<void> _pickAddress() async {
    try {
      final list = await _customerApi.getAddresses();
      if (!mounted) return;
      CustomerAddressDTO? selected;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (ctx) {
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.6,
            maxChildSize: 0.9,
            minChildSize: 0.4,
            builder: (context, controller) {
              int? currentId = _address?.addressId;
              return Column(
                children: [
                  const SizedBox(height: 8),
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 8),
                  const Text('Choose delivery address', style: TextStyle(fontWeight: FontWeight.bold)),
                  const Divider(),
                  Expanded(
                    child: list.isEmpty
                      ? const Center(child: Text('No addresses. Please add one in Addresses.'))
                      : ListView.builder(
                          controller: controller,
                          itemCount: list.length,
                          itemBuilder: (c, i) {
                            final a = list[i];
                            return RadioListTile<int>(
                              value: a.id!,
                              groupValue: currentId,
                              onChanged: (v) { currentId = v; selected = a; setState(() {}); Navigator.of(context).pop(); },
                              title: Text(a.address ?? ''),
                              subtitle: Text('${a.name ?? ''} · ${a.phoneNumber ?? ''}'),
                              secondary: a.isDefault == true ? const Icon(Icons.star, color: Colors.amber) : null,
                            );
                          },
                        ),
                  ),
                  const SizedBox(height: 8),
                ],
              );
            },
          );
        }
      );
      if (selected != null) {
        setState(() {
          _address = AddressSelectionDTO(
            addressId: selected!.id,
            deliveryAddress: selected!.address,
            recipientName: selected!.name,
            recipientPhone: selected!.phoneNumber,
            latitude: selected!.latitude,
            longitude: selected!.longitude,
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load addresses: $e')));
    }
  }

  @override
  void initState() {
    super.initState();
    _loadDefaultAddress();
  }

  Future<bool> _ensureNoWaitingPayment() async {
    try {
      final orders = await _orderApi.myOrders();
      final waiting = orders.where((o) => (o.status.toUpperCase() == 'WAITING_PAYMENT') || ((o.confirmStatus ?? '').toUpperCase() == 'WAITING_PAYMENT')).toList();
      if (waiting.isNotEmpty) {
        final w = waiting.first;
        if (!mounted) return false;
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Order pending payment'),
            content: Text('You have order #${w.orderNumber ?? w.id} waiting for payment. Cancel it to create a new order?'),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Later')),
              FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Cancel order')),
            ],
          ),
        );
        if (confirm == true) {
          await _orderApi.cancelOrder(w.id);
          return true;
        }
        return false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<void> _validateVoucher() async {
    final code = _voucherCtrl.text.trim();
    if (code.isEmpty) {
      setState(() {
        _voucherError = 'Please enter voucher code';
      });
      return;
    }

    try {
      final orderAmount = cartState.subtotal;
      final result = await _customerApi.validateVoucher(code, orderAmount);
      
      if (result['valid'] == true) {
        setState(() {
          _appliedVoucher = result['voucher'];
          _voucherDiscount = (result['discount'] as num).toDouble();
          _voucherError = '';
        });
        
        // Capture context before async operations
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Voucher applied! Saved \$${_voucherDiscount.toStringAsFixed(2)}'))
          );
        }
      } else {
        setState(() {
          _voucherError = result['message'] ?? 'Invalid voucher';
          _appliedVoucher = null;
          _voucherDiscount = 0.0;
        });
      }
    } catch (e) {
      setState(() {
        _voucherError = 'Failed to validate voucher: $e';
        _appliedVoucher = null;
        _voucherDiscount = 0.0;
      });
    }
  }

  void _removeVoucher() {
    setState(() {
      _voucherCtrl.clear();
      _appliedVoucher = null;
      _voucherDiscount = 0.0;
      _voucherError = '';
    });
  }

  void _viewMyVouchers() {
    Navigator.of(context).pushNamed('/my-vouchers');
  }

  double get _subtotal => cartState.subtotal;
  double get _total => _subtotal - _voucherDiscount;

  @override
  Widget build(BuildContext context) {
    final items = cartState.value;
    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // Items
          ...items.map((e) {
            final img = buildImageUrl(e.food.imageUrl);
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 64,
                        height: 64,
                        color: Colors.grey[200],
                        child: img.isEmpty ? const Icon(Icons.image_not_supported) : Image.network(img, fit: BoxFit.cover),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.food.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('${e.food.price.toStringAsFixed(2)} USD'),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(onPressed: () => setState(() => cartState.setQty(e.food.id, e.quantity - 1)), icon: const Icon(Icons.remove_circle_outline)),
                              Text('${e.quantity}'),
                              IconButton(onPressed: () => setState(() => cartState.setQty(e.food.id, e.quantity + 1)), icon: const Icon(Icons.add_circle_outline)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => setState(() => cartState.remove(e.food.id)), icon: const Icon(Icons.delete_outline)),
                  ],
                ),
              ),
            );
          }),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: Text('No items')),
            ),

          const SizedBox(height: 12),
          // Address
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Delivery address', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_address != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_address!.deliveryAddress ?? ''),
                        const SizedBox(height: 4),
                        Text('${_address!.recipientName ?? ''} · ${_address!.recipientPhone ?? ''}', style: const TextStyle(color: Colors.black54)),
                      ],
                    )
                  else
                    const Text('No address selected'),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: _pickAddress,
                      icon: const Icon(Icons.location_on_outlined),
                      label: const Text('Choose address'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                    validator: ValidationUtils.validateNote,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          // Payment method
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payment method', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  RadioListTile<String>(
                    value: 'PAYOS',
                    groupValue: _paymentMethod,
                    onChanged: (v) => setState(() => _paymentMethod = v!),
                    title: const Text('Pay by PayOS transfer'),
                    secondary: const Icon(Icons.qr_code),
                  ),
                  RadioListTile<String>(
                    value: 'CASH',
                    groupValue: _paymentMethod,
                    onChanged: (v) => setState(() => _paymentMethod = v!),
                    title: const Text('Cash on delivery'),
                    secondary: const Icon(Icons.payments_outlined),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          // Voucher & invoice
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Voucher', style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _viewMyVouchers,
                        icon: const Icon(Icons.card_giftcard),
                        label: const Text('View my vouchers'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_appliedVoucher == null) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _voucherCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Enter voucher code',
                              hintText: 'Eg: SALE10',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _validateVoucher,
                          child: const Text('Apply'),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green[200]!),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('✅ ${_appliedVoucher!['code']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text('Discount: -\$${_voucherDiscount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green)),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _removeVoucher,
                            child: const Text('Remove'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_voucherError.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(_voucherError, style: const TextStyle(color: Colors.red)),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Send invoice'),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Send e-invoice via email after payment',
                        child: Switch(
                          value: _needInvoice,
                          onChanged: (v) => setState(() => _needInvoice = v)
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          // Summary
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal:'),
                      Text('\$${_subtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  if (_voucherDiscount > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Voucher discount:'),
                        Text('-\$${_voucherDiscount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('\$${_total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _creating ? null : () async {
                // Capture context before async operations
                final messenger = ScaffoldMessenger.of(context);
                
                if (cartState.value.isEmpty) {
                  messenger.showSnackBar(const SnackBar(content: Text('Cart is empty')));
                  return;
                }
                if (_address == null) {
                  messenger.showSnackBar(const SnackBar(content: Text('Please choose a delivery address')));
                  return;
                }
                if (_total < 15.0) {
                  messenger.showSnackBar(const SnackBar(content: Text('Minimum total is 15 USD')));
                  return;
                }
                setState(() => _creating = true);
                
                // Capture context before async operations
                final navigator = Navigator.of(context);
                
                try {
                  // Prevent duplicate when there is an order waiting for payment
                  final ok = await _ensureNoWaitingPayment();
                  if (!ok) {
                    if (mounted) setState(() => _creating = false);
                    return;
                  }
                  final req = OrderRequestDTO(
                    foods: cartState.toOrderItems(),
                    note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
                    deliveryAddress: _address!,
                    voucherCode: _appliedVoucher?['code'],
                    needInvoice: _needInvoice,
                  );
                  final data = req.toJson();
                  data['paymentMethod'] = _paymentMethod; // PAYOS or CASH
                  final res = await _orderApi.createOrderRaw(data);
                  if (!mounted) return;
                  cartState.clear();
                  
                  messenger.showSnackBar(SnackBar(content: Text('Order created successfully (#${res.orderNumber ?? res.id})')));
                  if (_paymentMethod == 'CASH') {
                    // Cash: navigate to delivery tracking directly
                    navigator.pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => OrderDetailPage(orderId: res.id),
                      ),
                    );
                  } else {
                    // PayOS: open payment page
                    navigator.pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => PaymentPage(
                          orderId: res.id,
                          orderNumber: res.orderNumber ?? '${res.id}',
                          amount: res.totalPrice,
                        ),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    String msg = '$e';
                    if (e is DioException) {
                      final data = e.response?.data;
                      if (data is Map && data['message'] is String) msg = data['message'];
                      else if (data is String && data.isNotEmpty) msg = data;
                    }
                    messenger.showSnackBar(SnackBar(content: Text('Failed to create order: $msg')));
                  }
                } finally {
                  if (mounted) setState(() => _creating = false);
                }
              },
              icon: const Icon(Icons.check_circle_outline),
              label: _creating ? const CircularProgressIndicator(color: Colors.white) : const Text('Place order'),
            ),
          ),
        ],
      ),
    );
  }
} 