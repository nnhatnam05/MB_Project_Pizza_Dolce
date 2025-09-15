import 'package:dio/dio.dart';
import '../core/dio_client.dart';
import 'notification_models.dart';

class NotificationApi {
  final Dio _dio = DioClient().dio;

  Future<List<AppNotification>> getAll({bool unreadOnly = false}) async {
    final res = await _dio.get('/notification', queryParameters: {
      'unreadOnly': unreadOnly,
    });
    final data = (res.data as List).cast<Map<String, dynamic>>();
    return data.map(AppNotification.fromJson).toList();
  }

  Future<AppNotification> markRead(int id) async {
    final res = await _dio.put('/notification/$id/mark-read');
    return AppNotification.fromJson(res.data as Map<String, dynamic>);
  }
}


