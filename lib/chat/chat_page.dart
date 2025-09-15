import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_service.dart';
import '../utils/validation_utils.dart';
import '../widgets/home_footer.dart';

/// Main chat interface for customer support
/// 
/// Features:
/// - Real-time messaging with bot and human agents
/// - Streaming responses with typing indicators
/// - Message status tracking (sending/sent/failed)
/// - Smart auto-scroll and connection management
/// - Multi-language support (VI/EN)
/// - Session persistence and quick replies
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

/// State management for the chat interface
/// 
/// Handles:
/// - WebSocket connection and message handling
/// - UI state management (typing, streaming, connection)
/// - Message list and auto-scroll logic
/// - Session management and persistence
class _ChatPageState extends State<ChatPage> {
  /// Service for chat API and WebSocket communication
  final ChatService _service = ChatService();
  /// Controls scroll behavior and position tracking
  final ScrollController _scroll = ScrollController();
  /// Manages text input for new messages
  final TextEditingController _input = TextEditingController();
  /// List of all messages in the current session
  final List<_Msg> _messages = [];
  /// Subscription to incoming WebSocket messages
  StreamSubscription? _sub;
  /// Current chat session identifier
  String? _sessionId;
  /// Whether the bot is currently streaming a response
  bool _streaming = false;
  /// Accumulates streaming content from delta messages
  String _buffer = '';
  /// Current index for bottom navigation (Chat = 2)
  int _currentIndex = 2;

  // UI states similar to web
  /// Whether the chat session has been started
  bool _isStarted = false;
  /// Whether the bot is currently typing (showing indicator)
  bool _typing = false;
  /// Current language for the chat interface
  String _language = 'vi';
  /// Quick reply suggestions in Vietnamese
  static const List<String> _quickVi = ['Giờ giao hàng?', 'Gợi ý pizza ngon?', 'Phí giao hàng bao nhiêu?', 'Có lựa chọn chay không?'];
  /// Quick reply suggestions in English
  static const List<String> _quickEn = ['What are your delivery hours?', 'What pizzas do you recommend?', 'How much is the delivery fee?', 'Do you have vegetarian options?'];
  /// Whether to show quick reply suggestions
  bool _showQuick = true;
  /// Whether the rating dialog is currently open
  bool _showRatingDialog = false;
  
  // Connection status - single source of truth
  /// Whether the WebSocket connection is currently established
  bool _isConnected = false;
  /// Whether a connection attempt is currently in progress
  bool _isConnecting = false;
  /// Whether to show the reconnection banner
  bool _showReconnectBanner = false;
  
  // Auto-scroll state
  /// Whether the user is near the bottom of the chat (within 120px)
  bool _nearBottom = true;
  
  // Streaming optimization
  /// Timer for batching delta updates to reduce UI jank
  Timer? _deltaTimer;
  /// Buffer for accumulating delta content before updating UI
  String _deltaBuffer = '';

  @override
  void initState() {
    super.initState();
    _init();
    
    // Add scroll listener for smart auto-scroll
    _scroll.addListener(_onScroll);
  }

  /// Initializes the chat interface
  /// 
  /// Restores language preference and attempts to reuse existing session
  /// Falls back to fresh start if no valid session exists
  /// 
  /// Throws: May throw if service initialization fails
  Future<void> _init() async {
    try {
      await _service.init();

    // Restore language and sessionId
    final prefs = await SharedPreferences.getInstance();
    _language = prefs.getString('chatLang') ?? _language;
    setState(() {});

    _updateConnectionStatus(false, true);

    // Đồng bộ tên khách (nếu đã đăng nhập)
    await _service.syncCustomerName();

    // Try reuse session
    final existing = await _service.readStoredSessionId();
    if (existing != null && existing.isNotEmpty) {
      _sessionId = existing;
      _isStarted = true;
      // Load history before subscribing
      final history = await _service.loadHistory(existing);
      setState(() {
        _messages.clear();
        for (final m in history) {
          _messages.add(_Msg(
            sender: m['sender'] as String? ?? 'bot',
            content: (m['contentMasked'] ?? m['content'] ?? '').toString(),
            senderName: m['senderName']?.toString(),
            timestamp: m['createdAt'] != null 
              ? DateTime.parse(m['createdAt'].toString())
              : DateTime.now(),
            status: MessageStatus.sent,
          ));
        }
      });
      _sub?.cancel();
      _sub = _service.messages.listen(_handleMessage);
      await _service.connectAndSubscribe(existing);
      _updateConnectionStatus(false, false);
      _scrollBottom();
      return;
    }

    // Fresh start requires pressing Start button
    setState(() {
      _isStarted = false;
    });
    _updateConnectionStatus(false, false);
    } catch (e) {
      _updateConnectionStatus(false, false);
      debugPrint('Error in _init: $e');
    }
  }

  /// Creates a new chat session and loads initial content
  /// 
  /// Establishes WebSocket connection and sends greeting message
  /// Updates connection status throughout the process
  /// 
  /// Throws: May throw if session creation or connection fails
  Future<void> _startChat() async {
    try {
      _updateConnectionStatus(false, true);
      final sid = await _service.createSession(language: _language);
      final history = await _service.loadHistory(sid);
      setState(() {
        _sessionId = sid;
        _messages.clear();
        for (final m in history) {
          _messages.add(_Msg(
            sender: m['sender'] as String? ?? 'bot',
            content: (m['contentMasked'] ?? m['content'] ?? '').toString(),
            senderName: m['senderName']?.toString(),
            timestamp: m['createdAt'] != null 
              ? DateTime.parse(m['createdAt'].toString())
              : DateTime.now(),
            status: MessageStatus.sent,
          ));
        }
        _isStarted = true;
      });
      _sub?.cancel();
      _sub = _service.messages.listen(_handleMessage);
      await _service.connectAndSubscribe(sid);
      await _service.greet(sid);
      _updateConnectionStatus(true, false);
      _scrollBottom();
    } catch (e) {
      _updateConnectionStatus(false, false);
      // TODO: Show error message to user
      debugPrint('Error starting chat: $e');
    }
  }

  /// Updates connection status and manages reconnect banner visibility
  /// 
  /// [connected] - Whether the WebSocket connection is established
  /// [connecting] - Whether a connection attempt is in progress
  void _updateConnectionStatus(bool connected, bool connecting) {
    setState(() {
      _isConnected = connected;
      _isConnecting = connecting;
      _showReconnectBanner = !connected && !connecting;
    });
  }

  /// Determines if a date separator should be shown between messages
  /// 
  /// Compares dates (ignoring time) to detect day boundaries
  /// Returns true if messages are from different days
  bool _shouldShowDateSeparator(_Msg prev, _Msg current) {
    final prevDate = DateTime(prev.timestamp.year, prev.timestamp.month, prev.timestamp.day);
    final currentDate = DateTime(current.timestamp.year, current.timestamp.month, current.timestamp.day);
    return prevDate.isBefore(currentDate);
  }

  /// Returns localized text for date separators
  /// 
  /// Shows "Today/Hôm nay", "Yesterday/Hôm qua", or "dd/MM" format
  /// Respects current language setting
  String _getDateSeparator(DateTime timestamp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final messageDate = DateTime(timestamp.year, timestamp.month, timestamp.day);
    
    if (messageDate == today) {
      return _language == 'vi' ? 'Hôm nay' : 'Today';
    } else if (messageDate == yesterday) {
      return _language == 'vi' ? 'Hôm qua' : 'Yesterday';
    } else {
      return '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}';
    }
  }

  /// Formats timestamp for display in message bubbles
  /// 
  /// Returns time in "HH:MM" format (24-hour)
  /// Example: "14:30" for 2:30 PM
  String _formatTimestamp(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  /// Shows bottom sheet with message action options
  /// 
  /// Currently supports: Copy and Quote (placeholder)
  /// TODO: Implement actual copy and quote functionality
  void _showMessageOptions(_Msg message) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy),
              title: Text(_language == 'vi' ? 'Sao chép' : 'Copy'),
              onTap: () {
                // TODO: Copy to clipboard
                Navigator.of(ctx).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.format_quote),
              title: Text(_language == 'vi' ? 'Trích dẫn' : 'Quote'),
              onTap: () {
                // TODO: Handle quote
                Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Retries sending a failed message
  /// 
  /// Updates message status to sending, attempts to send, then updates to sent/failed
  /// Only works on failed messages with valid session
  Future<void> _retryMessage(_Msg message) async {
    if (message.status != MessageStatus.failed || _sessionId == null) return;
    
    // Update status to sending
    setState(() {
      final index = _messages.indexWhere((m) => m.id == message.id);
      if (index != -1) {
        _messages[index] = _messages[index].copyWith(status: MessageStatus.sending);
      }
    });
    
    try {
      await _service.sendMessage(_sessionId!, message.content, displayName: message.senderName);
      
      // Update status to sent
      setState(() {
        final index = _messages.indexWhere((m) => m.id == message.id);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(status: MessageStatus.sent);
        }
      });
    } catch (e) {
      // Update status back to failed
      setState(() {
        final index = _messages.indexWhere((m) => m.id == message.id);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(status: MessageStatus.failed);
        }
      });
    }
  }

  /// Handles incoming WebSocket messages and updates UI accordingly
  /// 
  /// Supports message types: start, delta, end, agent, user, closed
  /// Manages streaming state and prevents duplicate messages
  void _handleMessage(Map<String, dynamic> data) {
    final type = data['type']?.toString();
    if (type == 'start') {
      if (_streaming) {
        // Đã ở trạng thái streaming, bỏ qua START trùng để tránh tạo bong bóng rỗng thứ 2
        return;
      }
              setState(() {
          _streaming = true;
          _buffer = '';
          _typing = true;
          _messages.add(_Msg(sender: 'bot', content: '', timestamp: DateTime.now(), status: MessageStatus.sent));
        });
      return;
    }
    if (type == 'delta') {
      final delta = data['delta']?.toString() ?? '';
      _deltaBuffer += delta;
      
      // Cancel existing timer
      _deltaTimer?.cancel();
      
      // Set new timer to flush delta buffer
      _deltaTimer = Timer(const Duration(milliseconds: 50), () {
        if (_deltaBuffer.isNotEmpty) {
          setState(() {
            _buffer += _deltaBuffer;
            if (_messages.isNotEmpty && _messages.last.sender == 'bot') {
              _messages[_messages.length - 1] = _messages.last.copyWith(content: _buffer);
            } else {
              _messages.add(_Msg(sender: 'bot', content: _buffer, status: MessageStatus.sent));
            }
          });
          
          // Only auto-scroll if user is near bottom
          if (_nearBottom) {
            _scrollBottom();
          }
          
          _deltaBuffer = '';
        }
      });
      return;
    }
    if (type == 'end') {
      setState(() {
        _streaming = false;
        _typing = false;
      });
      _scrollBottom();
      return;
    }
    if (type == 'agent' || type == 'user') {
      // Bỏ qua echo từ chính khách (tránh duplicate)
      if (type == 'user') {
        return;
      }
      final text = data['content']?.toString();
      if (text != null && text.isNotEmpty) {
        setState(() {
          _messages.add(_Msg(sender: 'agent', content: text, senderName: data['senderName']?.toString() ?? 'Agent', timestamp: DateTime.now(), status: MessageStatus.sent));
        });
      }
      _scrollBottom();
      return;
    }
    if (type == 'closed') {
      // Chỉ hiển thị rating nếu chưa có dialog nào đang mở
      if (!_showRatingDialog) {
        _showRatingFromServer();
      }
      return;
    }
    // fallback text
    final text = data['content']?.toString();
    if (text != null && text.isNotEmpty) {
              setState(() { _messages.add(_Msg(sender: 'bot', content: text, timestamp: DateTime.now(), status: MessageStatus.sent)); });
      _scrollBottom();
    }
  }

  /// Scroll listener that updates _nearBottom state for smart auto-scroll
  /// Only triggers setState when the near-bottom state actually changes
  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final nearBottom = position.pixels >= position.maxScrollExtent - 120;
    if (_nearBottom != nearBottom) {
      setState(() => _nearBottom = nearBottom);
    }
  }

  bool _isNearBottom() {
    if (!_scroll.hasClients) return true;
    final position = _scroll.position;
    return position.pixels >= position.maxScrollExtent - 120;
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent + 80, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    });
  }

    /// Sends a text message from the input field
  /// 
  /// Updates message status and handles errors gracefully
  /// Only auto-scrolls if user is near bottom
  /// 
  /// Throws: May throw if message sending fails
  Future<void> _send() async {
    final text = _input.text.trim();
    if (_sessionId == null) return;
    
    // Validate message
    final messageError = ValidationUtils.validateMessage(text);
    if (messageError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(messageError)),
      );
      return;
    }
    
    _input.clear();
    
    // Đồng bộ tên trước khi gửi để đảm bảo hiển thị đúng
    await _service.syncCustomerName();
    final displayName = await _getDisplayName();
    
    final messageId = DateTime.now().millisecondsSinceEpoch.toString();
    
    setState(() { 
      _messages.add(_Msg(
        sender: 'user', 
        content: text, 
        senderName: displayName ?? 'Khách vãng lai', 
        timestamp: DateTime.now(),
        status: MessageStatus.sending,
        id: messageId,
      )); 
    });
    
    try {
      await _service.sendMessage(_sessionId!, text, displayName: displayName);
      
      // Update status to sent
      setState(() {
        final index = _messages.indexWhere((m) => m.id == messageId);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(status: MessageStatus.sent);
        }
      });
      
      if (_nearBottom) {
        _scrollBottom();
      }
    } catch (e) {
      // Update status to failed
      setState(() {
        final index = _messages.indexWhere((m) => m.id == messageId);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(status: MessageStatus.failed);
        }
      });
    }
  }

  /// Retrieves the customer's display name from SharedPreferences
  /// 
  /// Returns null if no name is stored or if it's empty/whitespace
  /// Used for personalizing user messages
  Future<String?> _getDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('customer_name');
    if (name != null && name.trim().isNotEmpty) return name.trim();
    return null;
  }

  Future<void> _showRating() async {
    if (!mounted || _showRatingDialog) return;
    setState(() => _showRatingDialog = true);
    
    int rating = 5;
    String note = '';
    await showDialog(context: context, builder: (ctx) {
      return AlertDialog(
        title: const Text('Đánh giá phiên hỗ trợ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<int>(
              value: rating,
              items: List.generate(5, (i) => DropdownMenuItem(value: i+1, child: Text('${i+1} sao'))),
              onChanged: (v) { if (v!=null) rating = v; },
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(hintText: 'Góp ý thêm (tuỳ chọn)'),
              onChanged: (v) => note = v,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: ()=> Navigator.of(ctx).pop(), child: const Text('Bỏ qua')),
          ElevatedButton(onPressed: ()=> Navigator.of(ctx).pop(), child: const Text('Gửi')),
        ],
      );
    });
    
    if (_sessionId != null) {
      await _service.rate(_sessionId!, rating, note: note);
      await _service.closeSession(_sessionId!);
      // reset local
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('chat_session_id');
      setState(() {
        _sessionId = null;
        _isStarted = false;
        _messages.clear();
        _showRatingDialog = false;
      });
    } else {
      setState(() => _showRatingDialog = false);
    }
  }

  Future<void> _showRatingFromServer() async {
    if (!mounted || _showRatingDialog) return;
    setState(() => _showRatingDialog = true);
    
    int rating = 5;
    String note = '';
    await showDialog(context: context, builder: (ctx) {
      return AlertDialog(
        title: const Text('Đánh giá phiên hỗ trợ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButton<int>(
              value: rating,
              items: List.generate(5, (i) => DropdownMenuItem(value: i+1, child: Text('${i+1} sao'))),
              onChanged: (v) { if (v!=null) rating = v; },
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(hintText: 'Góp ý thêm (tuỳ chọn)'),
              onChanged: (v) => note = v,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: ()=> Navigator.of(ctx).pop(), child: const Text('Bỏ qua')),
          ElevatedButton(onPressed: ()=> Navigator.of(ctx).pop(), child: const Text('Gửi')),
        ],
      );
    });
    
    if (_sessionId != null) {
      await _service.rate(_sessionId!, rating, note: note);
      // reset local
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('chat_session_id');
      setState(() {
        _sessionId = null;
        _isStarted = false;
        _messages.clear();
        _showRatingDialog = false;
      });
    } else {
      setState(() => _showRatingDialog = false);
    }
  }

  Future<void> _handover() async {
    if (_sessionId == null) return;
    await _service.handover(_sessionId!);
    setState(() { _messages.add(_Msg(sender: 'bot', content: 'Đã chuyển cuộc trò chuyện cho nhân viên hỗ trợ.', timestamp: DateTime.now(), status: MessageStatus.sent)); });
  }

  /// Handle bottom navigation tap events
  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
    
    switch (index) {
      case 0: // Home
        Navigator.of(context).pushReplacementNamed('/home');
        break;
      case 1: // Orders
        Navigator.of(context).pushReplacementNamed('/orders');
        break;
      case 2: // Chat - already here
        break;
      case 3: // Vouchers
        Navigator.of(context).pushReplacementNamed('/vouchers');
        break;
      case 4: // Profile
        Navigator.of(context).pushReplacementNamed('/profile');
        break;
    }
  }

  @override
  void dispose() {
    // Clean up all resources to prevent memory leaks
    _sub?.cancel();
    _deltaTimer?.cancel();
    _service.disconnect();
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quick = _language == 'vi' ? _quickVi : _quickEn;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false, // Remove back button
        title: Row(
          children: [
            // Connection status indicator
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isConnected 
                  ? Colors.green 
                  : _isConnecting 
                    ? Colors.orange 
                    : Colors.red,
              ),
            ),
            const Text('Hỗ trợ trực tuyến'),
          ],
        ),
        actions: [
          // Language selector in overflow menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            onSelected: (v) async {
              if (v == _language) return;
              final shouldCreateNew = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(_language == 'vi' ? 'Đổi ngôn ngữ' : 'Change Language'),
                  content: Text(_language == 'vi' 
                    ? 'Áp dụng cho phiên mới?' 
                    : 'Apply to new session?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text(_language == 'vi' ? 'Không' : 'No'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text(_language == 'vi' ? 'Có' : 'Yes'),
                    ),
                  ],
                ),
              ) ?? false;
              
              if (shouldCreateNew) {
                setState(() => _language = v);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('chatLang', v);
                // Reset session for new language
                if (_sessionId != null) {
                  await _service.closeSession(_sessionId!);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('chat_session_id');
                  setState(() {
                    _sessionId = null;
                    _isStarted = false;
                    _messages.clear();
                  });
                }
              } else {
                setState(() => _language = v);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('chatLang', v);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'vi',
                child: Row(
                  children: [
                    const Text('🇻🇳'),
                    const SizedBox(width: 8),
                    Text(_language == 'vi' ? 'Tiếng Việt' : 'Vietnamese'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'en',
                child: Row(
                  children: [
                    const Text('🇺🇸'),
                    const SizedBox(width: 8),
                    Text(_language == 'vi' ? 'Tiếng Anh' : 'English'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Chuyển người thật',
            onPressed: _handover,
            icon: const Icon(Icons.support_agent),
          ),
          IconButton(
            tooltip: 'Đóng & đánh giá',
            onPressed: _showRating,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
            body: Stack(
        children: [
          Column(
            children: [
              // Reconnection banner
              if (_showReconnectBanner)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  color: Colors.orange.shade100,
                  child: Row(
                    children: [
                      Icon(Icons.wifi_off, size: 16, color: Colors.orange.shade800),
                      const SizedBox(width: 8),
                      Text(
                        _language == 'vi' ? 'Đang thử kết nối lại...' : 'Reconnecting...',
                        style: TextStyle(color: Colors.orange.shade800, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length + (_typing ? 1 : 0),
                  itemBuilder: (ctx, i) {
                    if (i == _messages.length && _typing) {
                      return const _TypingIndicator();
                    }
                    final m = _messages[i];
                    final isAgent = m.sender == 'agent';
                    final isUser = m.sender == 'user';
                    final alignRight = isUser;
                    final bg = isUser ? Theme.of(context).colorScheme.primary : (isAgent ? Colors.white : const Color(0xfff1f5f9));
                    final color = isUser ? Colors.white : const Color(0xff0f172a);
                    final bubbleName = isUser ? (m.senderName ?? 'Khách vãng lai') : (isAgent ? (m.senderName ?? 'Agent') : 'Bot');
                    
                    return Column(
                      children: [
                        // Date separator (if needed)
                        if (i == 0 || _shouldShowDateSeparator(_messages[i-1], m))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _getDateSeparator(m.timestamp),
                                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                                ),
                              ),
                            ),
                          ),
                        Row(
                          mainAxisAlignment: alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
                          children: [
                            // Avatar for bot/agent
                            if (!isUser) ...[
                              Container(
                                width: 28,
                                height: 28,
                                margin: EdgeInsets.only(right: alignRight ? 0 : 8, left: alignRight ? 8 : 0),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isAgent ? Colors.blue.shade100 : Colors.grey.shade200,
                                ),
                                child: Icon(
                                  isAgent ? Icons.support_agent : Icons.smart_toy,
                                  size: 16,
                                  color: isAgent ? Colors.blue.shade700 : Colors.grey.shade600,
                                ),
                              ),
                            ],
                            Flexible(
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width * 0.75,
                                ),
                                margin: const EdgeInsets.symmetric(vertical: 6),
                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(isUser ? 14 : 4),
                                    topRight: Radius.circular(isUser ? 4 : 14),
                                    bottomLeft: Radius.circular(14),
                                    bottomRight: Radius.circular(14),
                                  ),
                                  border: Border.all(color: const Color(0xffe2e8f0)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 2,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        bubbleName,
                                        style: TextStyle(fontSize: 12, color: isUser ? Colors.white.withOpacity(0.8) : const Color(0xff64748b)),
                                      ),
                                    ),
                                    SelectableText(
                                      m.content,
                                      style: TextStyle(color: color),
                                      onTap: () {
                                        // Handle long press for copy/quote
                                        _showMessageOptions(m);
                                      },
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _formatTimestamp(m.timestamp),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: isUser ? Colors.white.withOpacity(0.7) : Colors.grey.shade500,
                                          ),
                                        ),
                                        // Message status indicator
                                        if (isUser) ...[
                                          if (m.status == MessageStatus.sending)
                                            SizedBox(
                                              width: 12,
                                              height: 12,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white.withOpacity(0.7)),
                                              ),
                                            )
                                          else if (m.status == MessageStatus.failed)
                                            GestureDetector(
                                              onTap: () => _retryMessage(m),
                                              child: Icon(
                                                Icons.refresh,
                                                size: 12,
                                                color: Colors.red.shade300,
                                              ),
                                            ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (_isConnecting) const LinearProgressIndicator(minHeight: 2),
              if (_isStarted)
                SafeArea(
                  top: false,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Colors.grey.shade200, width: 1),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Quick replies
                        if (_showQuick && _input.text.isEmpty)
                          Container(
                            height: 50,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: quick.length,
                              itemBuilder: (ctx, i) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  label: Text(quick[i], style: const TextStyle(fontSize: 12)),
                                  onPressed: () => _sendQuick(quick[i]),
                                  backgroundColor: Colors.grey.shade100,
                                  side: BorderSide(color: Colors.grey.shade300),
                                ),
                              ),
                            ),
                          ),
                        // Input field
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(color: Colors.grey.shade300),
                                  ),
                                  child: TextField(
                                    controller: _input,
                                    minLines: 1,
                                    maxLines: 4,
                                    decoration: InputDecoration(
                                      hintText: _language == 'vi' ? 'Nhập tin nhắn...' : 'Type message...',
                                      border: InputBorder.none,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    ),
                                    onSubmitted: (_) => _send(),
                                    onChanged: (text) {
                                      // Hide quick replies when typing
                                      if (text.isNotEmpty && _showQuick) {
                                        setState(() => _showQuick = false);
                                      } else if (text.isEmpty && !_showQuick) {
                                        setState(() => _showQuick = true);
                                      }
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: _input.text.trim().isNotEmpty 
                                    ? Theme.of(context).colorScheme.primary 
                                    : Colors.grey.shade300,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  onPressed: _input.text.trim().isNotEmpty ? _send : null,
                                  icon: Icon(
                                    Icons.send,
                                    color: _input.text.trim().isNotEmpty 
                                      ? Colors.white 
                                      : Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (!_isStarted)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.05),
                child: Center(
                  child: Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 48,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _language == 'vi' ? 'Bắt đầu trò chuyện' : 'Start Chat',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _language == 'vi' 
                              ? 'Thời gian phản hồi ~1-2 phút nếu chuyển người thật'
                              : 'Response time ~1-2 min if transferred to human',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                          ),
                          const SizedBox(height: 20),
                          // Sample questions
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: quick.take(3).map((q) => ActionChip(
                              label: Text(q, style: const TextStyle(fontSize: 12)),
                              onPressed: () => _sendQuick(q),
                              backgroundColor: Colors.grey.shade100,
                            )).toList(),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _startChat,
                            icon: const Icon(Icons.play_arrow),
                            label: Text(_language == 'vi' ? 'Bắt đầu trò chuyện' : 'Start Chat'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // FAB to scroll to bottom
          if (!_isNearBottom())
            Positioned(
              bottom: 80,
              right: 16,
              child: FloatingActionButton.small(
                onPressed: _scrollBottom,
                child: const Icon(Icons.keyboard_arrow_down),
              ),
            ),
        ],
      ),
      bottomNavigationBar: HomeFooter(
        currentIndex: _currentIndex,
        onTabTapped: _onTabTapped,
      ),
    );
  }

    Future<void> _sendQuick(String q) async {
    if (_sessionId == null) return;
    
    // Đồng bộ tên trước khi gửi để đảm bảo hiển thị đúng
    await _service.syncCustomerName();
    final displayName = await _getDisplayName();
    
    final messageId = DateTime.now().millisecondsSinceEpoch.toString();
    
    setState(() { 
      _messages.add(_Msg(
        sender: 'user', 
        content: q, 
        senderName: displayName ?? 'Khách vãng lai', 
        timestamp: DateTime.now(),
        status: MessageStatus.sending,
        id: messageId,
      )); 
    });
    
    try {
      await _service.sendMessage(_sessionId!, q, displayName: displayName);
      
      // Update status to sent
      setState(() {
        final index = _messages.indexWhere((m) => m.id == messageId);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(status: MessageStatus.sent);
        }
      });
      
      if (_nearBottom) {
        _scrollBottom();
      }
    } catch (e) {
      // Update status to failed
      setState(() {
        final index = _messages.indexWhere((m) => m.id == messageId);
        if (index != -1) {
          _messages[index] = _messages[index].copyWith(status: MessageStatus.failed);
        }
      });
    }
  }
}

/// Shows a typing indicator when the bot is responding
/// 
/// Mimics a bot message bubble with animated dots to show activity
class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Flexible(
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xfff1f5f9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xffe2e8f0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text('Bot', style: TextStyle(fontSize: 12, color: Color(0xff64748b))),
                ),
                Row(
                  children: const [
                    SizedBox(width: 6),
                    _Dot(), _Dot(), _Dot(),
                  ],
                ),
              ],
            ),
          ),
        )
      ],
    );
  }
}

/// Animated dot for the typing indicator
/// 
/// Fades in and out continuously to show typing activity
class _Dot extends StatefulWidget {
  const _Dot();
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  }
  
  @override
  void dispose() { 
    _c.dispose(); 
    super.dispose(); 
  }
  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _c, 
      child: const Text('•', style: TextStyle(fontSize: 18))
    );
  }
}

/// Represents the status of a message in the chat
enum MessageStatus { 
  /// Message is currently being sent
  sending, 
  /// Message was successfully sent
  sent, 
  /// Message failed to send and can be retried
  failed 
}

/// Represents a single message in the chat
/// 
/// Contains all necessary information for display, status tracking, and retry functionality
class _Msg {
  /// Who sent the message: 'user', 'bot', or 'agent'
  final String sender;
  /// The message content
  final String content;
  /// Display name of the sender (optional)
  final String? senderName;
  /// When the message was created
  final DateTime timestamp;
  /// Current status of the message
  final MessageStatus status;
  /// Unique identifier for retry functionality
  final String? id;
  
  /// Creates a new message
  /// 
  /// [sender] - Required: who sent the message
  /// [content] - Required: message content
  /// [senderName] - Optional: display name
  /// [timestamp] - Optional: creation time (defaults to now)
  /// [status] - Optional: message status (defaults to sent)
  /// [id] - Optional: unique identifier
  _Msg({
    required this.sender, 
    required this.content, 
    this.senderName, 
    DateTime? timestamp,
    this.status = MessageStatus.sent,
    this.id,
  }) : timestamp = timestamp ?? DateTime.now();
  
  /// Creates a copy of this message with updated fields
  /// 
  /// Only the specified fields will be updated, others remain unchanged
  _Msg copyWith({
    String? content, 
    MessageStatus? status,
    String? id,
  }) => _Msg(
    sender: sender, 
    content: content ?? this.content, 
    senderName: senderName, 
    timestamp: timestamp,
    status: status ?? this.status,
    id: id ?? this.id,
  );
} 