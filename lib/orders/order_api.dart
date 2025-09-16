import 'package:dio/dio.dart';
import '../core/dio_client.dart';
import '../auth/models.dart' show CustomerDetailDTO, CustomerAddressDTO; 
import '../utils/auth_error_handler.dart';
import '../utils/global_context.dart';
import 'order_models.dart';
import 'dart:convert';
import 'package:http_parser/http_parser.dart';

class CustomerApi {
  final Dio _dio = DioClient().dio;
  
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
  Future<CustomerDetailDTO> getMyDetail() async {
    return _handleApiCall(() async {
    final res = await _dio.get('/customer/me/detail');
    return CustomerDetailDTO.fromJson(res.data as Map<String, dynamic>);
    });
  }
  Future<List<CustomerAddressDTO>> getAddresses() async {
    return _handleApiCall(() async {
    final res = await _dio.get('/customer/addresses');
    final data = res.data as List;
    return data.map((e) => CustomerAddressDTO.fromJson(e as Map<String, dynamic>)).toList();
    });
  }
  Future<CustomerAddressDTO> createAddress(CustomerAddressDTO dto) async {
    final res = await _dio.post('/customer/addresses', data: dto.toJson());
    return CustomerAddressDTO.fromJson(res.data as Map<String, dynamic>);
  }
  Future<CustomerAddressDTO> updateAddress(int id, CustomerAddressDTO dto) async {
    final res = await _dio.put('/customer/addresses/$id', data: dto.toJson());
    return CustomerAddressDTO.fromJson(res.data as Map<String, dynamic>);
  }
  Future<void> deleteAddress(int id) async {
    await _dio.delete('/customer/addresses/$id');
  }
  Future<CustomerAddressDTO> setDefault(int id) async {
    final res = await _dio.put('/customer/addresses/$id/default');
    return CustomerAddressDTO.fromJson(res.data as Map<String, dynamic>);
  }

  Future<CustomerDetailDTO> updateMyDetail(CustomerDetailDTO detail) async {
    final form = FormData.fromMap({
      'detail': MultipartFile.fromString(
        jsonEncode(detail.toJson()),
        filename: 'detail.json',
        contentType: MediaType('application', 'json'),
      ),
    });
    final res = await _dio.put('/customer/me/detail', data: form);
    return CustomerDetailDTO.fromJson(res.data as Map<String, dynamic>);
  }

  Future<String> changePassword({required String oldPassword, required String newPassword}) async {
    try {
      final res = await _dio.post(
        '/customer/change-password',
        data: { 'oldPassword': oldPassword, 'newPassword': newPassword },
        options: Options(responseType: ResponseType.plain, validateStatus: (s) => true),
      );
      if (res.statusCode == 200) {
        return res.data?.toString() ?? 'Password changed successfully';
      } else {
        throw Exception(res.data?.toString() ?? 'Change password failed (${res.statusCode})');
      }
    } on DioException catch (e) {
      final msg = e.response?.data?.toString() ?? e.message ?? 'Change password failed';
      throw Exception(msg);
    }
  }

  // Validate voucher for order
  Future<Map<String, dynamic>> validateVoucher(String voucherCode, double orderAmount) async {
    try {
      final response = await _dio.post('/customer/vouchers/validate', data: {
        'voucherCode': voucherCode,
        'orderAmount': orderAmount,
      });
      return response.data;
    } catch (e) {
      throw Exception('Failed to validate voucher: $e');
    }
  }
}

class VoucherApi {
  final Dio _dio = DioClient().dio;
  Future<List<Map<String, dynamic>>> myVouchers() async {
    final res = await _dio.get('/customer/vouchers/my-vouchers');
    final data = res.data as List;
    return data.cast<Map<String, dynamic>>();
  }
  Future<List<Map<String, dynamic>>> publicVouchers() async {
    final res = await _dio.get('/customer/vouchers/public');
    final data = res.data as List;
    return data.cast<Map<String, dynamic>>();
  }
  Future<Map<String, dynamic>> claimByCode(String code) async {
    final res = await _dio.post('/customer/vouchers/claim/$code');
    return (res.data as Map<String, dynamic>);
  }
}

class OrderApi {
  final Dio _dio = DioClient().dio;
  Future<OrderResponseDTO> createOrder(OrderRequestDTO req) async {
    final res = await _dio.post('/orders/create', data: req.toJson());
    return OrderResponseDTO.fromJson(res.data as Map<String, dynamic>);
  }
  Future<OrderResponseDTO> createOrderRaw(Map<String, dynamic> data) async {
    final res = await _dio.post('/orders/create', data: data);
    return OrderResponseDTO.fromJson(res.data as Map<String, dynamic>);
  }
  Future<List<OrderResponseDTO>> myOrders() async {
    final res = await _dio.get('/orders/myorder');
    final data = res.data as List;
    return data.map((e) => OrderResponseDTO.fromJson(e as Map<String, dynamic>)).toList();
  }
  Future<OrderResponseDTO> getOrderById(int id) async {
    final res = await _dio.get('/orders/$id');
    return OrderResponseDTO.fromJson(res.data as Map<String, dynamic>);
  }
  Future<OrderResponseDTO> cancelOrder(int id, {String? reason}) async {
    final res = await _dio.put('/orders/cancel/$id', queryParameters: reason==null?null:{'reason': reason});
    return OrderResponseDTO.fromJson(res.data as Map<String, dynamic>);
  }

  // Update order (edit order)
  Future<OrderResponseDTO> updateOrder(int orderId, Map<String, dynamic> updateRequest) async {
    try {
      final response = await _dio.put('/orders/update/$orderId', data: updateRequest);
      return OrderResponseDTO.fromJson(response.data);
    } catch (e) {
      throw Exception('Failed to update order: $e');
    }
  }

  // Get PayOS payment URL for order
  Future<String> getPayOSPaymentUrl(int orderId) async {
    try {
      final response = await _dio.get(
        '/orders/payment/qr/$orderId',
        options: Options(responseType: ResponseType.plain),
      );
      return response.data.toString();
    } catch (e) {
      throw Exception('Failed to get payment URL: $e');
    }
  }
} 