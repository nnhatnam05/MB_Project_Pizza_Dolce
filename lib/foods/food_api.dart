import 'package:dio/dio.dart';
import '../core/dio_client.dart';
import 'food_models.dart';

class FoodApi {
  final Dio _dio = DioClient().dio;

  Future<List<Food>> getAll() async {
    final res = await _dio.get('/foods');
    final data = res.data as List;
    return data.map((e) => Food.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Food> getById(int id) async {
    final res = await _dio.get('/foods/$id');
    return Food.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Food>> filter({String? status, String? name, String? type}) async {
    final query = <String, dynamic>{};
    if (status != null) query['status'] = status;
    if (name != null) query['name'] = name;
    if (type != null) query['type'] = type;
    final res = await _dio.get('/foods/filter', queryParameters: query);
    final data = res.data as List;
    return data.map((e) => Food.fromJson(e as Map<String, dynamic>)).toList();
  }
} 