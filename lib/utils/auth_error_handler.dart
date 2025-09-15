import 'package:flutter/material.dart';
import '../core/token_storage.dart';

/// Utility class để xử lý lỗi authentication 401
class AuthErrorHandler {
  static const int _snackbarDuration = 5; // seconds
  
  /// Xử lý lỗi 401 - Phiên đăng nhập hết hạn
  static Future<void> handle401Error(BuildContext context) async {
    // Xóa token đã hết hạn
    await TokenStorage.clear();
    
    if (!context.mounted) return;
    
    // Hiển thị thông báo user-friendly
    _showSessionExpiredSnackbar(context);
    
    // Redirect về trang login ngay lập tức (không delay)
    if (context.mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/login',
        (route) => false, // Remove all previous routes
      );
    }
  }
  
  /// Hiển thị thông báo phiên đăng nhập hết hạn
  static void _showSessionExpiredSnackbar(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    
    // Đóng snackbar hiện tại nếu có
    messenger.clearSnackBars();
    
    // Hiển thị snackbar mới
    messenger.showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Phiên đăng nhập hết hạn',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Vui lòng đăng nhập lại',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[600],
        duration: const Duration(seconds: _snackbarDuration),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        action: SnackBarAction(
          label: 'Đăng nhập',
          textColor: Colors.white,
          onPressed: () {
            Navigator.of(context).pushNamedAndRemoveUntil(
              '/login',
              (route) => false,
            );
          },
        ),
      ),
    );
  }
  
  /// Kiểm tra xem có phải lỗi 401 không
  static bool isUnauthorizedError(dynamic error) {
    if (error == null) return false;
    
    // Kiểm tra các trường hợp lỗi 401 khác nhau
    final errorString = error.toString().toLowerCase();
    
    return errorString.contains('401') ||
           errorString.contains('unauthorized') ||
           errorString.contains('unauthenticated') ||
           errorString.contains('invalid token') ||
           errorString.contains('token expired') ||
           errorString.contains('jwt expired');
  }
  
  /// Xử lý lỗi general - kiểm tra và xử lý 401 nếu cần
  static Future<void> handleError(BuildContext context, dynamic error) async {
    if (isUnauthorizedError(error)) {
      await handle401Error(context);
    }
  }
  
  /// Show loading dialog khi đang logout
  static void showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Đang đăng xuất...'),
          ],
        ),
      ),
    );
  }
} 