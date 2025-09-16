import 'dart:io';

import 'package:dio/dio.dart';
import '../core/dio_client.dart';

class ComplaintApi {
  final Dio _dio = DioClient().dio;

  Future<int> createComplaint({required int orderId, required String type, required String reason}) async {
    final res = await _dio.post('/complaints', data: {
      'orderId': orderId,
      'type': type,
      'reason': reason,
    });
    // backend returns id or raw number
    final data = res.data;
    if (data is int) return data;
    if (data is String) return int.tryParse(data) ?? 0;
    if (data is Map && data['id'] != null) return int.parse(data['id'].toString());
    return 0;
  }

  Future<List<dynamic>> getMessages(int complaintId) async {
    final res = await _dio.get('/complaints/$complaintId/messages');
    return (res.data as List?) ?? [];
  }

  Future<void> sendMessage(int complaintId, String message) async {
    await _dio.post('/complaints/$complaintId/messages', data: { 'message': message });
  }

  Future<String> uploadAttachment(int complaintId, File file) async {
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path, filename: file.path.split(Platform.pathSeparator).last),
    });
    final res = await _dio.post(
      '/complaints/$complaintId/attachments',
      data: form,
      options: Options(responseType: ResponseType.plain),
    );
    return res.data?.toString() ?? '';
  }

  Future<Map<String, dynamic>> getComplaint(int complaintId) async {
    final res = await _dio.get('/complaints/$complaintId');
    return (res.data as Map).cast<String, dynamic>();
  }
}


