import 'package:flutter/material.dart';
import '../core/dio_client.dart';

/// Global context provider để có thể access context từ bất kì đâu
class GlobalContext {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  
  /// Get current context
  static BuildContext? get currentContext => navigatorKey.currentState?.context;
  
  /// Check if context is available and mounted
  static bool get hasContext => currentContext != null && currentContext!.mounted;
  
  /// Initialize context cho DioClient
  static void initDioContext() {
    if (hasContext) {
      DioClient.setContext(currentContext!);
    }
  }
  
  /// Clear context cho DioClient
  static void clearDioContext() {
    DioClient.clearContext();
  }
} 