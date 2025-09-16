import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../app_config.dart';
import 'token_storage.dart';
import '../utils/auth_error_handler.dart';

class DioClient {
  DioClient._internal();
  static final DioClient _instance = DioClient._internal();
  factory DioClient() => _instance;
  
  // Store context for 401 handling
  static BuildContext? _context;
  
  /// Set context for auto-handling 401 errors
  static void setContext(BuildContext context) {
    _context = context;
  }
  
  /// Clear context when not needed
  static void clearContext() {
    _context = null;
  }

  final Dio dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )
    ..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await TokenStorage.readToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (e, handler) async {
        if (e.response?.statusCode == 401) {
          // Clear token
          await TokenStorage.clear();
          
          // Auto-handle 401 if context is available
          if (_context != null && _context!.mounted) {
            await AuthErrorHandler.handle401Error(_context!);
          }
          
          // Forward error to avoid hanging futures/UI
          return handler.next(e);
        }
        handler.next(e);
      },
    ));
} 