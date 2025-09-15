import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = kDebugMode ? 'http://10.0.2.2:8080/api' : 'http://your-prod-host/api';
  static const String wsNativeUrl = kDebugMode ? 'ws://10.0.2.2:8080/ws-native' : 'ws://your-prod-host/ws-native';

  // Google Sign-In Configuration
  // Web Client ID (for server verification)
  static const String googleWebClientId = '820863045757-bchip9abkhu4h8om190hmmg7sd6t6cq2.apps.googleusercontent.com';
  
  // Android Client ID (for mobile app)
  static const String googleAndroidClientId = '820863045757-30j9es9v30ltnk3lqera90nijpcapplp.apps.googleusercontent.com';
  
  // iOS Client ID (for iOS app)
  static const String googleIosClientId = '820863045757-uiaiscujfl7jiu61pn9nglgd45ecjlod.apps.googleusercontent.com';
  static const String legacySockJsUrl = 'ws://10.0.2.2:8080/ws/websocket';
} 