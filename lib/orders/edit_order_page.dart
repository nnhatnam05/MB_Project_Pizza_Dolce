import 'package:flutter/material.dart';
import '../orders/order_api.dart';
import '../orders/order_models.dart';
import '../foods/food_models.dart';
import '../foods/food_api.dart';
import '../core/url_utils.dart';

class EditOrderPage extends StatefulWidget {
  final int orderId;
  
  const EditOrderPage({
    super.key,
    required this.orderId,
  });

  @override
  State<EditOrderPage> createState() => _EditOrderPageState();
}

class _EditOrderPageState extends State<EditOrderPage> {
  final _orderApi = OrderApi();
  final _foodApi = FoodApi();
  final _noteCtrl = TextEditingController();

  OrderResponseDTO? _order;
  bool _loadingOrder = true;
  bool _loadingFoods = true;
  bool _saving = false;
  String _error = '';

  // Items trong đơn hiện tại
  final List<_OrderItem> _items = [];

  // Toàn bộ món AVAILABLE để thêm
  List<Food> _availableFoods = [];
  String _search = '';
  String _selectedType = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loadingOrder = true;
      _loadingFoods = true;
      _error = '';
    });
    try {
      // Tải order
      final ord = await _orderApi.getOrderById(widget.orderId);
      // Tải foods AVAILABLE
      final foods = await _foodApi.filter(status: 'AVAILABLE');

      // Map items hiện tại từ order
      final items = <_OrderItem>[];
      for (final f in ord.foodList ?? const []) {
        // Tìm thông tin ảnh/type nếu có trong foods
        final match = foods.where((x) => x.id == f.id).toList();
        items.add(_OrderItem(
          id: f.id,
          name: f.name,
          price: f.price,
          quantity: f.quantity ?? 1,
          imageUrl: match.isNotEmpty ? match.first.imageUrl : null,
          type: match.isNotEmpty ? match.first.type : null,
        ));
      }

      setState(() {
        _order = ord;
        _noteCtrl.text = ord.note ?? '';
        _items
          ..clear()
          ..addAll(items);
        _availableFoods = foods;
        _loadingOrder = false;
        _loadingFoods = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loadingOrder = false;
        _loadingFoods = false;
      });
    }
  }

  // Tính tổng
  double get _total => _items.fold(0.0, (sum, it) => sum + it.price * it.quantity);

  // Thêm/xoá/sửa số lượng
  void _incQty(int id) {
    setState(() {
      final idx = _items.indexWhere((it) => it.id == id);
      if (idx >= 0) {
        _items[idx] = _items[idx].copyWith(quantity: _items[idx].quantity + 1);
      }
    });
  }

  void _decQty(int id) {
    setState(() {
      final idx = _items.indexWhere((it) => it.id == id);
      if (idx >= 0) {
        final newQty = _items[idx].quantity - 1;
        if (newQty <= 0) {
          _items.removeAt(idx);
        } else {
          _items[idx] = _items[idx].copyWith(quantity: newQty);
        }
      }
    });
  }

  void _removeItem(int id) {
    setState(() => _items.removeWhere((it) => it.id == id));
  }

  void _addFood(Food food) {
    setState(() {
      final idx = _items.indexWhere((it) => it.id == food.id);
      if (idx >= 0) {
        _items[idx] = _items[idx].copyWith(quantity: _items[idx].quantity + 1);
      } else {
        _items.add(_OrderItem(
          id: food.id,
          name: food.name,
          price: food.price,
          quantity: 1,
          imageUrl: food.imageUrl,
          type: food.type,
        ));
      }
    });
  }

  List<Food> get _filteredFoods {
    var list = _availableFoods;
    if (_selectedType != 'ALL') {
      list = list.where((f) => (f.type ?? '').toUpperCase() == _selectedType).toList();
    }
    if (_search.trim().isNotEmpty) {
      final q = _search.trim().toLowerCase();
      list = list.where((f) => f.name.toLowerCase().contains(q)).toList();
    }
    return list;
  }

  Future<void> _save() async {
    if (_order == null) return;
    if (_items.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đơn hàng phải có ít nhất 1 món')));
      }
      return;
    }
    setState(() => _saving = true);
    try {
      final req = OrderRequestDTO(
        foods: _items.map((e) => FoodOrderItemDTO(id: e.id, quantity: e.quantity)).toList(),
        deliveryAddress: AddressSelectionDTO(
          deliveryAddress: _order!.deliveryAddress,
          recipientName: _order!.recipientName,
          recipientPhone: _order!.recipientPhone,
          latitude: _order!.deliveryLatitude,
          longitude: _order!.deliveryLongitude,
        ),
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        voucherCode: _order!.voucherCode,
      );
      await _orderApi.updateOrder(widget.orderId, req.toJson());
      if (!mounted) return;
      final nav = Navigator.of(context);
      final msg = ScaffoldMessenger.of(context);
      msg.showSnackBar(const SnackBar(content: Text('Đã lưu thay đổi đơn hàng')));
      nav.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi lưu: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancel() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => const _CancelDialog(),
    );
    if (reason == null) return;
    try {
      await _orderApi.cancelOrder(widget.orderId, reason: reason);
      if (!mounted) return;
      final nav = Navigator.of(context);
      final msg = ScaffoldMessenger.of(context);
      msg.showSnackBar(const SnackBar(content: Text('Đã huỷ đơn hàng')));
      nav.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi huỷ đơn: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = <String>['ALL', 'PIZZA', 'APPETIZERS', 'SALADS', 'DRINKS', 'PASTA_MAIN', 'OTHER'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chỉnh sửa đơn hàng'),
      ),
      body: _loadingOrder || _loadingFoods
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 56, color: Colors.red),
                      const SizedBox(height: 12),
                      Text('Lỗi: $_error'),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadData, child: const Text('Thử lại')),
                    ],
                  ),
                )
              : _order == null
                  ? const Center(child: Text('Không tìm thấy đơn'))
                  : _order!.status != 'WAITING_PAYMENT'
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.lock_clock, size: 64, color: Colors.orange),
                              const SizedBox(height: 12),
                              const Text('Chỉ có thể chỉnh sửa khi đơn ở trạng thái Chờ thanh toán'),
                              const SizedBox(height: 12),
                              OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Quay lại')),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.all(12),
                                children: [
                                  // Tóm tắt đơn
                                  Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('#${_order!.orderNumber ?? _order!.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 4),
                                          Text('Địa chỉ: ${_order!.deliveryAddress ?? ''}', style: const TextStyle(color: Colors.black54)),
                                          const SizedBox(height: 12),
                                          const Text('Món trong đơn', style: TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 8),
                                          if (_items.isEmpty)
                                            const Padding(
                                              padding: EdgeInsets.symmetric(vertical: 16),
                                              child: Center(child: Text('Chưa có món nào')),
                                            )
                                          else
                                            ..._items.map((it) {
                                              final img = buildImageUrl(it.imageUrl);
                                              return Card(
                                                margin: const EdgeInsets.symmetric(vertical: 6),
                                                child: Padding(
                                                  padding: const EdgeInsets.all(8),
                                                  child: Row(
                                                    children: [
                                                      ClipRRect(
                                                        borderRadius: BorderRadius.circular(8),
                                                        child: Container(
                                                          width: 56,
                                                          height: 56,
                                                          color: Colors.grey[200],
                                                          child: (it.imageUrl ?? '').isEmpty
                                                              ? const Icon(Icons.image_not_supported)
                                                              : Image.network(img, fit: BoxFit.cover),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            Text(it.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                                                            const SizedBox(height: 4),
                                                            Text('\$${it.price.toStringAsFixed(2)}'),
                                                          ],
                                                        ),
                                                      ),
                                                      Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          IconButton(onPressed: () => _decQty(it.id), icon: const Icon(Icons.remove_circle_outline)),
                                                          Text('${it.quantity}'),
                                                          IconButton(onPressed: () => _incQty(it.id), icon: const Icon(Icons.add_circle_outline)),
                                                        ],
                                                      ),
                                                      IconButton(onPressed: () => _removeItem(it.id), icon: const Icon(Icons.delete_outline, color: Colors.red)),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            }),
                                          const Divider(),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text('Tổng:'),
                                              Text('\$${_total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          TextField(
                                            controller: _noteCtrl,
                                            decoration: const InputDecoration(labelText: 'Ghi chú (tuỳ chọn)'),
                                            maxLines: 2,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  // Tìm kiếm & lọc loại
                                  Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(12.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Thêm món', style: TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 8),
                                          TextField(
                                            onChanged: (v) => setState(() => _search = v),
                                            decoration: const InputDecoration(
                                              hintText: 'Tìm món...',
                                              prefixIcon: Icon(Icons.search),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          SizedBox(
                                            height: 38,
                                            child: ListView.separated(
                                              scrollDirection: Axis.horizontal,
                                              itemCount: types.length,
                                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                                              itemBuilder: (context, i) {
                                                final t = types[i];
                                                final selected = _selectedType == t;
                                                return ChoiceChip(
                                                  label: Text(t),
                                                  selected: selected,
                                                  onSelected: (_) => setState(() => _selectedType = t),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 8),

                                  // Danh sách món để thêm
                                  _loadingFoods
                                      ? const Center(child: CircularProgressIndicator())
                                      : Column(
                                          children: _filteredFoods.map((f) {
                                            final img = buildImageUrl(f.imageUrl);
                                            final inCart = _items.any((it) => it.id == f.id);
                                            return Card(
                                              child: ListTile(
                                                leading: ClipRRect(
                                                  borderRadius: BorderRadius.circular(8),
                                                  child: Container(
                                                    width: 50,
                                                    height: 50,
                                                    color: Colors.grey[200],
                                                    child: (f.imageUrl ?? '').isEmpty
                                                        ? const Icon(Icons.image_not_supported)
                                                        : Image.network(img, fit: BoxFit.cover),
                                                  ),
                                                ),
                                                title: Text(f.name),
                                                subtitle: Text('\$${f.price.toStringAsFixed(2)}'),
                                                trailing: ElevatedButton(
                                                  onPressed: () => _addFood(f),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: inCart ? Colors.green : null,
                                                    foregroundColor: inCart ? Colors.white : null,
                                                  ),
                                                  child: Text(inCart ? 'Đã thêm' : 'Thêm'),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                ],
                              ),
                            ),

                            // Nút hành động dưới cùng
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, -2)),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _cancel,
                                      icon: const Icon(Icons.cancel_outlined),
                                      label: const Text('Huỷ đơn'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _saving ? null : _save,
                                      icon: _saving
                                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                          : const Icon(Icons.save_outlined),
                                      label: const Text('Lưu thay đổi'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
    );
  }
}

class _OrderItem {
  final int id;
  final String name;
  final double price;
  final int quantity;
  final String? imageUrl;
  final String? type;
  _OrderItem({required this.id,required this.name,required this.price,required this.quantity,this.imageUrl,this.type});
  _OrderItem copyWith({int? id,String? name,double? price,int? quantity,String? imageUrl,String? type}) => _OrderItem(
    id: id ?? this.id,
    name: name ?? this.name,
    price: price ?? this.price,
    quantity: quantity ?? this.quantity,
    imageUrl: imageUrl ?? this.imageUrl,
    type: type ?? this.type,
  );
}

class _CancelDialog extends StatefulWidget {
  const _CancelDialog();
  @override
  State<_CancelDialog> createState() => _CancelDialogState();
}

class _CancelDialogState extends State<_CancelDialog> {
  String _selected = '';
  final _customCtrl = TextEditingController();
  final List<String> _reasons = const [
    'Thay đổi ý định',
    'Đặt nhầm đơn',
    'Giao hàng quá chậm',
    'Vấn đề thanh toán',
    'Khác',
  ];
  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Xác nhận huỷ đơn'),
      content: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Vui lòng chọn lý do:'),
            const SizedBox(height: 8),
            ..._reasons.map((r) => RadioListTile<String>(
              title: Text(r),
              value: r,
              groupValue: _selected,
              onChanged: (v) => setState(() => _selected = v ?? ''),
            )),
            if (_selected == 'Khác')
              TextField(
                controller: _customCtrl,
                decoration: const InputDecoration(
                  hintText: 'Nhập lý do khác...',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Đóng')),
        ElevatedButton(
          onPressed: _selected.isEmpty || (_selected == 'Khác' && _customCtrl.text.trim().isEmpty) ? null : () {
            final reason = _selected == 'Khác' ? _customCtrl.text.trim() : _selected;
            Navigator.of(context).pop(reason);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          child: const Text('Xác nhận huỷ'),
        ),
      ],
    );
  }
} 