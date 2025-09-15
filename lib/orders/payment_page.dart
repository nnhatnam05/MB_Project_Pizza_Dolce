import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'order_api.dart';
import 'detail_delivery_page.dart';

class PaymentPage extends StatefulWidget {
  final int orderId;
  final String orderNumber;
  final double amount;
  
  const PaymentPage({
    super.key,
    required this.orderId,
    required this.orderNumber,
    required this.amount,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final _api = OrderApi();
  String? _paymentUrl;
  bool _loading = true;
  bool _error = false;
  String _errorMessage = '';
  bool _paymentCompleted = false;
  bool _successHandled = false;
  bool _cancelHandled = false;

  @override
  void initState() {
    super.initState();
    _loadPaymentUrl();
  }

  Future<void> _loadPaymentUrl() async {
    try {
      setState(() => _loading = true);
      final url = await _api.getPayOSPaymentUrl(widget.orderId);
      setState(() {
        _paymentUrl = url;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = true;
        _errorMessage = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _checkPaymentStatus() async {
    try {
      final order = await _api.getOrderById(widget.orderId);
      if (order.status == 'PAID') {
        setState(() => _paymentCompleted = true);
        _handlePaymentSuccess();
      }
    } catch (e) {
      // Ignore errors during status check
    }
  }

  Future<void> _pollUntilPaid({int maxTries = 5, Duration interval = const Duration(seconds: 2)}) async {
    for (int i = 0; i < maxTries; i++) {
      if (!mounted) return;
      await _checkPaymentStatus();
      if (_paymentCompleted) return;
      await Future.delayed(interval);
    }
  }

  String _normalize(String url) => url.toLowerCase();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Thanh toán #${widget.orderNumber}'),
        backgroundColor: const Color(0xFF232F54),
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Đang tải trang thanh toán...'),
                ],
              ),
            )
          : _error
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Lỗi: $_errorMessage'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadPaymentUrl,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : _paymentUrl == null
                  ? const Center(child: Text('Không có URL thanh toán'))
                  : WebViewWidget(
                      controller: WebViewController()
                        ..setJavaScriptMode(JavaScriptMode.unrestricted)
                        ..setNavigationDelegate(
                          NavigationDelegate(
                            onNavigationRequest: (NavigationRequest request) {
                              final url = _normalize(request.url);
                              if (url.contains('payos/return') || url.contains('payment/payos/return')) {
                                _pollUntilPaid();
                                return NavigationDecision.navigate;
                              } else if (url.contains('payos/cancel') || url.contains('payment/payos/cancel')) {
                                return NavigationDecision.navigate;
                              }
                              return NavigationDecision.navigate;
                            },
                            onPageFinished: (String url) {
                              final u = _normalize(url);
                              if (u.contains('payos/return') || u.contains('payment/payos/return')) {
                                Future.delayed(const Duration(milliseconds: 500), () async {
                                  if (!_paymentCompleted) {
                                    await _pollUntilPaid();
                                  }
                                });
                              } else if (u.contains('payos/cancel') || u.contains('payment/payos/cancel')) {
                                Future.delayed(const Duration(milliseconds: 300), () {
                                  _handlePaymentCancelled();
                                });
                              }
                            },
                          ),
                        )
                        ..loadRequest(Uri.parse(_paymentUrl!)),
                    ),
    );
  }

  void _handlePaymentSuccess() {
    if (_successHandled) return;
    _successHandled = true;
    if (!mounted) return;
    Navigator.of(context).pop();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => DetailDeliveryPage(orderId: widget.orderId)),
    );
  }

  void _handlePaymentCancelled() {
    if (_cancelHandled) return;
    _cancelHandled = true;
    if (!mounted) return;
    Navigator.of(context).pop();
    Navigator.of(context).pushReplacementNamed('/orders');
  }
} 