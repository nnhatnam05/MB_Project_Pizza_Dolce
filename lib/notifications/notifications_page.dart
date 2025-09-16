import 'package:flutter/material.dart';
import 'notification_api.dart';
import 'notification_models.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _api = NotificationApi();
  bool _loading = true;
  bool _unreadOnly = false;
  List<AppNotification> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _api.getAll(unreadOnly: _unreadOnly);
      if (!mounted) return;
      setState(() => _items = data);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load notifications: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markRead(int id) async {
    try {
      await _api.markRead(id);
      if (!mounted) return;
      setState(() {
        _items = _items.map((n) => n.id == id ? AppNotification(
          id: n.id,
          title: n.title,
          message: n.message,
          type: n.type,
          read: true,
          createdAt: n.createdAt,
        ) : n).toList();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Unable to mark as read: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
        backgroundColor: const Color(0xFF232F54),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_unreadOnly ? Icons.markunread_mailbox : Icons.all_inbox),
            onPressed: () {
              setState(() => _unreadOnly = !_unreadOnly);
              _load();
            },
            tooltip: _unreadOnly ? 'Show all' : 'Unread only',
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
                ? ListView(children: const [SizedBox(height: 200), Center(child: Text('No notifications'))])
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final n = _items[index];
                      return Dismissible(
                        key: ValueKey(n.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: n.read ? Colors.grey : Colors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(n.read ? Icons.done_all : Icons.mark_email_read, color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          if (!n.read) await _markRead(n.id);
                          return false; // keep item; we only mark read
                        },
                        child: _NotificationCard(n: n, scheme: scheme, onTap: () => _onTap(n)),
                      );
                    },
                  ),
      ),
    );
  }

  void _onTap(AppNotification n) {
    if (!n.read) _markRead(n.id);
    // TODO: Navigate to detail based on type if needed
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification n;
  final ColorScheme scheme;
  final VoidCallback onTap;
  const _NotificationCard({required this.n, required this.scheme, required this.onTap});

  Color _typeColor(String type) {
    switch (type.toUpperCase()) {
      case 'ORDER':
        return Colors.orange;
      case 'DELIVERY':
        return Colors.blue;
      case 'PROMO':
        return Colors.green;
      case 'SYSTEM':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: n.read ? Colors.white : scheme.primaryContainer.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _typeColor(n.type).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.notifications, color: _typeColor(n.type)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          n.title.isEmpty ? 'Notification' : n.title,
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black.withOpacity(0.85)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        timeAgo(n.createdAt),
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    n.message,
                    style: const TextStyle(color: Colors.black87),
                  ),
                  if (!n.read) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _typeColor(n.type),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('New', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    )
                  ]
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}


