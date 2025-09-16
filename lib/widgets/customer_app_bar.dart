import 'package:flutter/material.dart';
import '../cart/cart_state.dart';
import '../core/token_storage.dart';
import '../orders/order_api.dart';
import '../auth/models.dart';
import '../profile/profile_page.dart';

class CustomerAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const CustomerAppBar({super.key, required this.title});

  int _totalQty() {
    return cartState.value.fold(0, (sum, e) => sum + e.quantity);
  }

  Future<void> _openMenu(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final token = await TokenStorage.readToken();
    if (token == null || token.isEmpty) {
      navigator.pushNamedAndRemoveUntil('/login', (_) => false);
      return;
    }
    CustomerDetailDTO? detail;
    String? provider;
    try {
      detail = await CustomerApi().getMyDetail();
      final dynamic prov = detail.customer != null ? detail.customer!["provider"] : null;
      provider = prov is String ? prov : null;
    } catch (_) {}
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.35,
          minChildSize: 0.25,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, controller) {
            return SafeArea(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 22,
                        backgroundColor: Color(0xFFEFEFF5),
                        child: Icon(Icons.person, color: Color(0xFF232F54)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, ${detail?.fullName ?? 'Customer'}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                            ),
                            if (provider != null && provider.toUpperCase() == 'GOOGLE')
                              const Text('Google Account', style: TextStyle(color: Colors.black54, fontSize: 12)),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          await TokenStorage.clear();
                          if (context.mounted) {
                            navigator.pushNamedAndRemoveUntil('/login', (_) => false);
                          }
                        },
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 24),
                  ListTile(
                    leading: const Text('📍'),
                    title: const Text('Manage Addresses'),
                    onTap: () {
                      navigator.pop();
                      navigator.pushNamed('/addresses');
                    },
                  ),
                  if (provider == null || provider.toUpperCase() != 'GOOGLE')
                    ListTile(
                      leading: const Text('🔑'),
                      title: const Text('Change Password'),
                      onTap: () async {
                        navigator.pop();
                        final oldCtrl = TextEditingController();
                        final newCtrl = TextEditingController();
                        final confirmCtrl = TextEditingController();
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (dCtx) {
                            return AlertDialog(
                              title: const Text('Change Password'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    controller: oldCtrl,
                                    obscureText: true,
                                    decoration: const InputDecoration(labelText: 'Current password'),
                                  ),
                                  TextField(
                                    controller: newCtrl,
                                    obscureText: true,
                                    decoration: const InputDecoration(labelText: 'New password'),
                                  ),
                                  TextField(
                                    controller: confirmCtrl,
                                    obscureText: true,
                                    decoration: const InputDecoration(labelText: 'Confirm new password'),
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(dCtx).pop(false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.of(dCtx).pop(true),
                                  child: const Text('Change'),
                                ),
                              ],
                            );
                          },
                        );
                        if (ok == true) {
                          try {
                            await CustomerApi().changePassword(oldPassword: oldCtrl.text, newPassword: newCtrl.text);
                            if (context.mounted) {
                              messenger.showSnackBar(const SnackBar(content: Text('Password changed successfully')));
                            }
                          } catch (e) {
                            if (context.mounted) {
                              messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
                            }
                          }
                        }
                      },
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: const Color(0xFF232F54),
      foregroundColor: Colors.white,
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.menu),
        onPressed: () => _openMenu(context),
      ),
      actions: [
        // Notifications
        IconButton(
          icon: const Icon(Icons.notifications),
          onPressed: () => Navigator.of(context).pushNamed('/notifications'),
          tooltip: 'Notifications',
        ),
        ValueListenableBuilder<List<CartItem>>(
          valueListenable: cartState,
          builder: (context, items, child) {
            final total = _totalQty();
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: () => Navigator.of(context).pushNamed('/cart'),
                ),
                if (total > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        total.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.person),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfilePage()),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
} 