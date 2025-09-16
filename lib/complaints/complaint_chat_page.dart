import 'dart:io';
import 'dart:convert'; // to decode JSON
// import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import 'package:url_launcher/url_launcher.dart'; // to open links

import '../app_config.dart';
// import '../core/dio_client.dart';
import 'complaint_api.dart';

class ComplaintChatPage extends StatefulWidget {
  final int complaintId;
  const ComplaintChatPage({super.key, required this.complaintId});

  @override
  State<ComplaintChatPage> createState() => _ComplaintChatPageState();
}

class _ComplaintChatPageState extends State<ComplaintChatPage> {
  final _api = ComplaintApi();
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<dynamic> _messages = [];
  Map<String, dynamic>? _header;
  bool _uploading = false;
  bool _closed = false;
  String _closedMsg = '';

  StompClient? _stomp;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.complaintId;
    final msgs = await _api.getMessages(id);
    final header = await _api.getComplaint(id);
    final st = (header['status'] ?? '').toString().toUpperCase();
    if (st == 'RESOLVED' || st == 'APPROVED' || st == 'REJECTED') {
      _closed = true;
      _closedMsg =
          'Your request has been processed. The result has been sent to your email.';
    }
    if (!mounted) return;
    setState(() {
      _messages = msgs;
      _header = header;
    });
    _connectWs();
  }

  void _connectWs() {
    _stomp?.deactivate();
    _stomp = StompClient(
      config: StompConfig(
        url: AppConfig.wsNativeUrl,
        onConnect: (frame) {
          _stomp!.subscribe(
            destination: '/topic/complaints/${widget.complaintId}',
            callback: (f) async {
              final body = f.body ?? '';
              if (body.isNotEmpty &&
                  (body.startsWith('{') || body.startsWith('['))) {
                final data =
                    jsonDecode(body) as Map<String, dynamic>; // FIXED
                final t =
                    (data['type'] ?? '').toString().toUpperCase();
                if (t == 'ADMIN_APPROVED' ||
                    t == 'ADMIN_REJECTED' ||
                    t == 'STAFF_DECIDE_REFUND' ||
                    t == 'STAFF_DECIDE_REDELIVER' ||
                    t == 'STAFF_REJECTED' ||
                    t == 'REFUND_COMPLETED') {
                  setState(() {
                    _closed = true;
                    _closedMsg = t.contains('REJECT')
                        ? 'Your request was rejected. The result has been sent to your email.'
                        : 'Your request has been processed. The result has been sent to your email.';
                  });
                  try {
                    final h =
                        await _api.getComplaint(widget.complaintId);
                    if (mounted) setState(() {
                      _header = h;
                    });
                  } catch (_) {}
                  return;
                }
                setState(() {
                  _messages = [..._messages, data];
                });
                _scrollToEnd();
              }
            },
          );
        },
      ),
    );
    _stomp!.activate();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    if (_closed) return;
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    await _api.sendMessage(widget.complaintId, text);
    _textCtrl.clear();
  }

  Future<void> _pickAndUpload() async {
    if (_closed) return;
    final picker = ImagePicker();
    final x = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1600,
        maxHeight: 1600);
    if (x == null) return;
    final file = File(x.path);
    if (await file.length() > 10 * 1024 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File is too large (max 10MB)')),
      );
      return;
    }
    setState(() {
      _uploading = true;
    });
    try {
      await _api.uploadAttachment(widget.complaintId, file);
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _stomp?.deactivate();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = _header;
    return Scaffold(
      appBar: AppBar(title: const Text('Complaint Support')),
      body: Column(
        children: [
          if (h != null) _buildHeader(h),
          if (_closed)
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border:
                    Border.all(color: Colors.green.shade200),
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle,
                    color: Colors.green),
                const SizedBox(width: 8),
                Expanded(child: Text(_closedMsg))
              ]),
            ),
          Expanded(child: _buildMessages()),
          if (!_closed) _buildInput(),
        ],
      ),
    );
  }

  Widget _buildHeader(Map<String, dynamic> h) {
    final status = (h['status'] ?? '').toString();
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
        color: Colors.white,
      ),
      child: Row(children: [
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Complaint reason',
                    style:
                        TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(h['reason']?.toString() ?? '—'),
              ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.indigo.shade50,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(status),
        ),
      ]),
    );
  }

  Widget _buildMessages() {
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.all(12),
      itemCount: _messages.length,
      itemBuilder: (context, i) {
        final m = _messages[i];
        final isAttachment = m['url'] != null &&
            (m['message'] == null ||
                m['message'].toString().isEmpty);
        final mine =
            (m['senderType'] ?? '').toString().toUpperCase() ==
                'CUSTOMER';
        final align = mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start;
        final bubbleColor =
            mine ? Colors.green.shade50 : Colors.grey.shade200;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          alignment:
              mine ? Alignment.centerRight : Alignment.centerLeft,
          child:
              Column(crossAxisAlignment: align, children: [
            if (isAttachment)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: (m['mimeType']
                            ?.toString()
                            .startsWith('image/') ??
                        false)
                    ? GestureDetector(
                        onTap: () => launchUrl(Uri.parse(_abs(m['url']))),
                        child: SizedBox(
                          width: MediaQuery.of(context).size.width * 0.75,
                          height: 300,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              _abs(m['url']),
                              fit: BoxFit.contain,
                              errorBuilder: (c, e, s) => const SizedBox(
                                child: Icon(Icons.broken_image),
                              ),
                            ),
                          ),
                        ),
                      )
                    : SizedBox(
                        width: 240,
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: VideoPlayerWidget(
                              url: _abs(m['url'])),
                        ),
                      ),
              )
            else
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        mine
                            ? 'You'
                            : (m['senderType']?.toString() ??
                                'Support'),
                        style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54),
                      ),
                      Text(m['message']?.toString() ?? ''),
                    ]),
              ),
          ]),
        );
      },
    );
  }

  String _abs(String? u) {
    if (u == null || u.isEmpty) return '';
    // Normalize to current API origin to avoid mismatched LAN IP vs emulator host
    final api = AppConfig.apiBaseUrl; // e.g. http://10.0.2.2:8080/api
    final idx = api.indexOf('/api');
    final origin = idx > 0 ? api.substring(0, idx) : api; // http://10.0.2.2:8080
    if (u.startsWith('http')) {
      final uri = Uri.parse(u);
      final base = Uri.parse(origin);
      final replaced = uri.replace(scheme: base.scheme, host: base.host, port: base.hasPort ? base.port : null);
      return replaced.toString();
    }
    if (u.startsWith('/api')) return origin + u;
    if (u.startsWith('/uploads') || u.startsWith('/static')) return origin + u;
    if (u.startsWith('/')) return origin + '/api' + u;
    return origin + '/api/' + u;
  }

  Widget _buildInput() {
    return SafeArea(
      child: Padding(
        padding:
            const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _textCtrl,
              decoration: const InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(),
              ),
              minLines: 1,
              maxLines: 4,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed:
                _uploading ? null : _pickAndUpload,
            icon: _uploading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2),
                  )
                : const Icon(Icons.attach_file),
          ),
          const SizedBox(width: 4),
          ElevatedButton(
              onPressed: _send,
              child: const Text('Send')),
        ]),
      ),
    );
  }
}

class VideoPlayerWidget extends StatefulWidget {
  final String url;
  const VideoPlayerWidget({super.key, required this.url});
  @override
  State<VideoPlayerWidget> createState() =>
      _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState
    extends State<VideoPlayerWidget> {
  @override
  Widget build(BuildContext context) {
    // Lightweight: show play icon; click to open video link
    return InkWell(
      onTap: () => launchUrl(Uri.parse(widget.url)),
      child: const Center(
          child: Icon(Icons.play_circle_fill, size: 48)),
    );
  }
}
