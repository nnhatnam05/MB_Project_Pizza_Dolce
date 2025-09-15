import 'package:flutter/material.dart';
import '../core/url_utils.dart';
import 'food_api.dart';
import 'food_models.dart';
import '../cart/cart_state.dart';
import '../widgets/home_header.dart';

class FoodListPage extends StatefulWidget {
  const FoodListPage({super.key});

  @override
  State<FoodListPage> createState() => _FoodListPageState();
}

class _FoodListPageState extends State<FoodListPage> {
  final _api = FoodApi();
  List<Food> _foods = [];
  bool _loading = true;
  String? _type;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _api.filter(type: _type);
      setState(() => _foods = data);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _addToCart(Food food) {
    cartState.add(food);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã thêm ${food.name} vào giỏ hàng'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = (ModalRoute.of(context)?.settings.arguments ?? {}) as Map?;
    final t = args != null ? args['type'] as String? : null;
    if (t != _type) {
      _type = t;
      _load();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_foods.isEmpty) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _type == null ? 'All Foods' : _type!.replaceAll('_', ' ').toLowerCase().split(' ').map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
    return Scaffold(
      backgroundColor: const Color(0xFF232F54), // Dark background for food list page
      appBar: HomeHeader(
        title: title,
        showBackButton: true,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                itemCount: _foods.length,
                itemBuilder: (ctx, i) {
                  final f = _foods[i];
                  final img = buildImageUrl(f.imageUrl);
                  final soldOut = (f.status?.toUpperCase() == 'UNAVAILABLE');
                  return InkWell(
                    onTap: () => Navigator.of(context).pushNamed('/food', arguments: f),
                    child: Stack(
                      children: [
                        Opacity(
                          opacity: soldOut ? 0.55 : 1,
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: img.isEmpty
                                      ? const Icon(Icons.image_not_supported, size: 48, color: Color(0xFF232F54))
                                      : Image.network(img, fit: BoxFit.cover),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF232F54))),
                                      const SizedBox(height: 4),
                                      Text('${f.price.toStringAsFixed(2)} USD', style: const TextStyle(color: Colors.black87)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (soldOut)
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: const Color(0xFF232F54), borderRadius: BorderRadius.circular(8)),
                              child: const Text('Sold Out', style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        // Nút + để thêm vào giỏ hàng
                        if (!soldOut)
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: FloatingActionButton.small(
                              onPressed: () => _addToCart(f),
                              backgroundColor: const Color(0xFF232F54),
                              foregroundColor: Colors.white,
                              child: const Icon(Icons.add),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
} 