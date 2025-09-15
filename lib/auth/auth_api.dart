import 'package:dio/dio.dart';
import '../core/dio_client.dart';
import 'models.dart';

class AuthApi {
  final Dio _dio = DioClient().dio;

  Future<CustomerLoginResponse> loginCustomer(CustomerLoginRequest req) async {
    try {
      final res = await _dio.post('/customer/login', data: req.toJson(), options: Options(validateStatus: (s) => true));
      if (res.statusCode == 200) {
        return CustomerLoginResponse.fromJson(res.data as Map<String, dynamic>);
      }
      // BE trả text khi 401
      final msg = res.data?.toString() ?? 'Login failed (${res.statusCode})';
      throw Exception(msg);
    } on DioException catch (e) {
      final msg = e.response?.data?.toString() ?? e.message ?? 'Login failed';
      throw Exception(msg);
    }
  }

  Future<void> signup(CustomerSignupRequest req) async {
    await _dio.post('/customer/register', data: req.toJson());
  }

  Future<void> verifySignup(CustomerVerifyCodeRequest req) async {
    await _dio.post('/customer/verify-code', data: req.toJson());
  }

  Future<void> forgotPassword(ForgotPasswordRequest req) async {
    await _dio.post(
      '/customer/forgot-password',
      data: req.toJson(),
      options: Options(responseType: ResponseType.plain),
    );
  }

  Future<void> resetPassword(ResetPasswordRequest req) async {
    await _dio.post(
      '/customer/reset-password',
      data: req.toJson(),
      options: Options(responseType: ResponseType.plain),
    );
  }

  Future<CustomerLoginResponse> googleLogin(String idToken) async {
    final res = await _dio.post('/customer/google-login', data: { 'idToken': idToken });
    return CustomerLoginResponse.fromJson(res.data as Map<String, dynamic>);
  }
} 