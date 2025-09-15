import '../core/token_storage.dart';
import '../utils/auth_error_handler.dart';
import '../utils/global_context.dart';
import 'auth_api.dart';
import 'models.dart';

class AuthRepository {
  final AuthApi _api;
  AuthRepository({AuthApi? api}) : _api = api ?? AuthApi();

  Future<void> login(String email, String password) async {
    try {
    final res = await _api.loginCustomer(CustomerLoginRequest(email: email, password: password));
    await TokenStorage.saveToken(res.token);
    } catch (e) {
      if (GlobalContext.hasContext) {
        await AuthErrorHandler.handleError(GlobalContext.currentContext!, e);
      }
      
      // Nếu là lỗi 401, không rethrow để ẩn thông báo lỗi thô
      if (AuthErrorHandler.isUnauthorizedError(e)) {
        throw Exception('Phiên đăng nhập hết hạn');
      }
      
      rethrow;
    }
  }

  Future<void> googleLogin(String idToken) async {
    final res = await _api.googleLogin(idToken);
    await TokenStorage.saveToken(res.token);
  }

  Future<void> signup(String email, String fullName, String password) async {
    await _api.signup(CustomerSignupRequest(email: email, password: password, fullName: fullName));
  }

  Future<void> verifySignup(String email, String fullName, String password, String code) async {
    await _api.verifySignup(CustomerVerifyCodeRequest(email: email, fullName: fullName, password: password, code: code));
  }

  Future<void> forgotPassword(String email) async {
    await _api.forgotPassword(ForgotPasswordRequest(email: email));
  }

  Future<void> resetPassword(String email, String code, String newPassword) async {
    await _api.resetPassword(ResetPasswordRequest(email: email, code: code, newPassword: newPassword));
  }

  Future<void> logout() async {
    await TokenStorage.clear();
  }
} 