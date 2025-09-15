import 'package:flutter/material.dart';
import 'auth_error_handler.dart';

/// Utility class để xử lý lỗi UI và ẩn thông báo lỗi thô
class UIErrorHandler {
  /// Hiển thị thông báo lỗi user-friendly
  static void showUserFriendlyError(BuildContext context, dynamic error) {
    // Nếu là lỗi 401, không hiển thị gì (đã được xử lý tự động)
    if (AuthErrorHandler.isUnauthorizedError(error)) {
      return;
    }
    
    // Xử lý các lỗi khác với thông báo user-friendly
    String message = _getUserFriendlyMessage(error);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[600],
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
  
  /// Chuyển đổi lỗi technical thành message user-friendly
  static String _getUserFriendlyMessage(dynamic error) {
    if (error == null) return 'Đã xảy ra lỗi không xác định';
    
    final errorString = error.toString().toLowerCase();
    
    // Network errors
    if (errorString.contains('network') || errorString.contains('connection')) {
      return 'Không thể kết nối mạng. Vui lòng kiểm tra kết nối internet.';
    }
    
    if (errorString.contains('timeout')) {
      return 'Kết nối bị timeout. Vui lòng thử lại.';
    }
    
    // Server errors
    if (errorString.contains('500') || errorString.contains('server')) {
      return 'Lỗi máy chủ. Vui lòng thử lại sau.';
    }
    
    if (errorString.contains('404')) {
      return 'Không tìm thấy dữ liệu.';
    }
    
    if (errorString.contains('403')) {
      return 'Bạn không có quyền truy cập.';
    }
    
    // Validation errors
    if (errorString.contains('validation') || errorString.contains('invalid')) {
      return 'Dữ liệu không hợp lệ. Vui lòng kiểm tra lại.';
    }
    
    // Generic error
    return 'Đã xảy ra lỗi. Vui lòng thử lại.';
  }
  
  /// Wrap function với error handling
  static Future<T?> safeCall<T>(
    BuildContext context,
    Future<T> Function() function, {
    String? customErrorMessage,
  }) async {
    try {
      return await function();
    } catch (e) {
      // Nếu là lỗi 401, không hiển thị gì (đã được xử lý tự động)
      if (AuthErrorHandler.isUnauthorizedError(e)) {
        return null;
      }
      
      // Hiển thị thông báo user-friendly
      if (context.mounted) {
        if (customErrorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(customErrorMessage),
              backgroundColor: Colors.red[600],
              duration: const Duration(seconds: 4),
            ),
          );
        } else {
          showUserFriendlyError(context, e);
        }
      }
      
      return null;
    }
  }
} 