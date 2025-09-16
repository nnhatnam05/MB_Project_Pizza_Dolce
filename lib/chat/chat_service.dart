import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

import '../app_config.dart';
import '../core/dio_client.dart';
import '../utils/auth_error_handler.dart';
import '../utils/global_context.dart';

class ChatService {
  ChatService._internal();
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;

  final Dio _dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl, connectTimeout: const Duration(seconds: 10)));
  
  /// Wrapper method to handle 401 errors automatically
  Future<T> _handleApiCall<T>(Future<T> Function() apiCall) async {
    try {
      return await apiCall();
    } catch (e) {
      if (GlobalContext.hasContext) {
        await AuthErrorHandler.handleError(GlobalContext.currentContext!, e);
      }
      
      // If 401 unauthorized, throw a friendly English message
      if (AuthErrorHandler.isUnauthorizedError(e)) {
        throw Exception('Session expired. Please sign in again.');
      }
      
      rethrow;
    }
  }
  
  StompClient? _stompClient;
  bool _connected = false;
  String? _sessionId;
  StreamController<Map<String, dynamic>>? _messageController;
  Stream<Map<String, dynamic>> get messages {
    _messageController ??= StreamController<Map<String, dynamic>>.broadcast();
    return _messageController!.stream;
  }
  
  // Connection status stream
  Stream<bool> get connectionStatus => Stream.periodic(const Duration(milliseconds: 500), (_) => _connected);

  // Streaming state
  bool _streaming = false;
  String _buffer = '';

  // Reconnect control
  int _reconnectAttempts = 0;

  Future<void> init() async {
    _messageController ??= StreamController<Map<String, dynamic>>.broadcast();
  }

  // Session persistence
  static const String _kSessionKey = 'chat_session_id';

  Future<String?> readStoredSessionId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kSessionKey);
  }

  Future<void> storeSessionId(String? sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    if (sessionId == null || sessionId.isEmpty) {
      await prefs.remove(_kSessionKey);
    } else {
      await prefs.setString(_kSessionKey, sessionId);
    }
  }

  // No-auth: token not required
  Future<String?> _getToken() async {
    return null;
  }

  Future<bool> ensureLoggedIn() async {
    return true;
  }

  Future<String> createSession({String language = 'vi'}) async {
    final res = await _dio.post('/chat/session', data: {'language': language});
    final sid = res.data['sessionId'] as String;
    _sessionId = sid;
    await storeSessionId(sid);
    return sid;
  }

  Future<List<Map<String, dynamic>>> loadHistory(String sessionId) async {
    final res = await _dio.get('/chat/history', queryParameters: {'sessionId': sessionId});
    final data = (res.data as List).cast<Map<String, dynamic>>();
    return data;
  }

  Future<void> greet(String sessionId) async {
    try {
      await _dio.post('/chat/greet', data: {'sessionId': sessionId});
    } catch (_) {}
  }

  Future<void> sendMessage(String sessionId, String message, {String? displayName}) async {
    await _dio.post('/chat/message', data: {
      'sessionId': sessionId,
      'message': message,
      if (displayName != null && displayName.isNotEmpty) 'displayName': displayName,
    });
  }

  Future<void> rate(String sessionId, int rating, {String? note}) async {
    await _dio.post('/chat/rate', data: {
      'sessionId': sessionId,
      'rating': rating,
      if (note != null && note.isNotEmpty) 'note': note,
    });
  }

  Future<void> handover(String sessionId) async {
    await _dio.post('/chat/handover', data: {'sessionId': sessionId});
  }

  Future<void> closeSession(String sessionId) async {
    try {
      await _dio.post('/chat/close', data: {'sessionId': sessionId});
    } catch (_) {}
  }

  Future<void> syncCustomerName() async {
    try {
      final dioAuth = DioClient().dio; // has Authorization interceptor
      final res = await dioAuth.get('/customer/me/detail');
      final data = res.data as Map<String, dynamic>?;
      final name = (data?['name']?.toString()?.trim().isNotEmpty ?? false)
          ? data!['name'].toString().trim()
          : ((data?['fullName']?.toString()?.trim().isNotEmpty ?? false)
              ? data!['fullName'].toString().trim()
              : (data?['username']?.toString() ?? ''));
      final prefs = await SharedPreferences.getInstance();
      if (name.isNotEmpty) {
        await prefs.setString('customer_name', name);
      } else {
        await prefs.remove('customer_name');
      }
    } catch (_) {
      // anonymous user; clear cached name
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('customer_name');
    }
  }

  Future<String> ensureSession({required String language}) async {
    // Try reuse existing sessionId
    final current = _sessionId ?? await readStoredSessionId();
    if (current != null && current.isNotEmpty) {
      // validate by querying history
      try {
        await _dio.get('/chat/history', queryParameters: {'sessionId': current});
        _sessionId = current;
        return current;
      } catch (_) {
        // invalid -> create new
      }
    }
    final sid = await createSession(language: language);
    return sid;
  }

  Future<void> connectAndSubscribe(String sessionId) async {
    _sessionId = sessionId;
    _stompClient?.deactivate();

    // ensure message controller exists to avoid NPE when pushing events
    _messageController ??= StreamController<Map<String, dynamic>>.broadcast();

    _stompClient = StompClient(
      config: StompConfig(
        url: AppConfig.wsNativeUrl,
        onConnect: _onConnect,
        onWebSocketError: (dynamic error) {
          if (kDebugMode) print('[STOMP] WebSocket error: $error');
          _connected = false;
          _scheduleReconnect();
        },
        onStompError: (StompFrame f) {
          if (kDebugMode) print('[STOMP] STOMP error: ${f.body}');
          _connected = false;
          _scheduleReconnect();
        },
        onDisconnect: (f) {
          if (kDebugMode) print('[STOMP] Disconnected');
          _connected = false;
          _scheduleReconnect();
        },
        connectionTimeout: const Duration(seconds: 10),
      ),
    );

    _stompClient!.activate();
  }

  void _scheduleReconnect() {
    if (_reconnectAttempts >= 3) return;
    _reconnectAttempts += 1;
    Future.delayed(Duration(seconds: 2 * _reconnectAttempts), () {
      final sid = _sessionId;
      if (!_connected && sid != null) {
        if (kDebugMode) print('[STOMP] Reconnecting attempt $_reconnectAttempts');
        try {
          connectAndSubscribe(sid);
        } catch (_) {}
      }
    });
  }

  void _onConnect(StompFrame frame) {
    _connected = true;
    _reconnectAttempts = 0;
    if (kDebugMode) print('[STOMP] Connected');
    final sid = _sessionId;
    if (sid == null) return;

    _stompClient!.subscribe(destination: '/topic/chat/$sid', callback: (StompFrame f) {
      final body = f.body ?? '';
      try {
        if (body.isNotEmpty && (body.startsWith('{') || body.startsWith('['))) {
          final data = json.decode(body) as Map<String, dynamic>;
          // Skip user echo to avoid duplicates in UI
          final type = data['type']?.toString();
          if (type == 'user') {
            return;
          }
          // Manage streaming states similar to web
          if (type == 'start') {
            _streaming = true;
            _buffer = '';
          } else if (type == 'delta') {
            final delta = data['delta']?.toString() ?? '';
            _buffer += delta;
          } else if (type == 'end') {
            _streaming = false;
          }
          _messageController?.add(data);
        } else {
          _messageController?.add({'type': 'text', 'content': body});
        }
      } catch (_) {
        _messageController?.add({'type': 'text', 'content': body});
      }
    });
  }

  bool get isConnected => _connected;

  Future<void> disconnect() async {
    try {
      _stompClient?.deactivate();
    } finally {
      _connected = false;
    }
  }
} 