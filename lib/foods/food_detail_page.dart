import 'package:flutter/material.dart';
import '../core/url_utils.dart';
import 'food_models.dart';
import '../cart/cart_state.dart';
import '../widgets/home_header.dart';

class FoodDetailPage extends StatelessWidget {
  const FoodDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final f = ModalRoute.of(context)!.settings.arguments as Food;
    final img = buildImageUrl(f.imageUrl);
    final soldOut = (f.status?.toUpperCase() == 'UNAVAILABLE');
    return Scaffold(
      backgroundColor: const Color(0xFF232F54), // Dark background for food detail page
      appBar: HomeHeader(
        title: f.name,
        showBackButton: true,
      ),
      body: ListView(
        children: [
          AspectRatio(
            aspectRatio: 16/10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                img.isEmpty ? const Center(child: Icon(Icons.image, size: 64, color: Color(0xFF232F54))) : Image.network(img, fit: BoxFit.cover),
                if (soldOut)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xFF232F54), borderRadius: BorderRadius.circular(8)),
                      child: const Text('Sold Out', style: TextStyle(color: Colors.white)),
                    ),
                  )
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF232F54))),
                    const SizedBox(height: 8),
                    Text('${f.price.toStringAsFixed(2)} USD', style: const TextStyle(fontSize: 18, color: Colors.black87)),
                    const SizedBox(height: 12),
                    Text(f.description ?? 'Không có mô tả'),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: soldOut ? null : () { cartState.add(f, qty: 1); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã thêm vào giỏ'))); },
                        icon: const Icon(Icons.add_shopping_cart),
                        label: const Text('Thêm vào giỏ hàng'),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 