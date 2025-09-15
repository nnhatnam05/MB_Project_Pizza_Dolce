import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'models.g.dart';

@JsonSerializable()
class AuthRequest extends Equatable {
  final String username;
  final String password;
  const AuthRequest({required this.username, required this.password});
  factory AuthRequest.fromJson(Map<String, dynamic> json) => _$AuthRequestFromJson(json);
  Map<String, dynamic> toJson() => _$AuthRequestToJson(this);
  @override
  List<Object?> get props => [username, password];
}

@JsonSerializable()
class CustomerLoginRequest extends Equatable {
  final String email;
  final String password;
  const CustomerLoginRequest({required this.email, required this.password});
  factory CustomerLoginRequest.fromJson(Map<String, dynamic> json) => _$CustomerLoginRequestFromJson(json);
  Map<String, dynamic> toJson() => _$CustomerLoginRequestToJson(this);
  @override
  List<Object?> get props => [email, password];
}

@JsonSerializable()
class CustomerLoginResponse extends Equatable {
  final String token;
  const CustomerLoginResponse({required this.token});
  factory CustomerLoginResponse.fromJson(Map<String, dynamic> json) => _$CustomerLoginResponseFromJson(json);
  Map<String, dynamic> toJson() => _$CustomerLoginResponseToJson(this);
  @override
  List<Object?> get props => [token];
}

@JsonSerializable()
class CustomerSignupRequest extends Equatable {
  final String email;
  final String password;
  final String fullName;
  const CustomerSignupRequest({required this.email, required this.password, required this.fullName});
  factory CustomerSignupRequest.fromJson(Map<String, dynamic> json) => _$CustomerSignupRequestFromJson(json);
  Map<String, dynamic> toJson() => _$CustomerSignupRequestToJson(this);
  @override
  List<Object?> get props => [email, password, fullName];
}

@JsonSerializable()
class CustomerVerifyCodeRequest extends Equatable {
  final String email;
  final String fullName;
  final String password;
  final String code;
  const CustomerVerifyCodeRequest({required this.email, required this.fullName, required this.password, required this.code});
  factory CustomerVerifyCodeRequest.fromJson(Map<String, dynamic> json) => _$CustomerVerifyCodeRequestFromJson(json);
  Map<String, dynamic> toJson() => _$CustomerVerifyCodeRequestToJson(this);
  @override
  List<Object?> get props => [email, fullName, password, code];
}

@JsonSerializable()
class ForgotPasswordRequest extends Equatable {
  final String email;
  const ForgotPasswordRequest({required this.email});
  factory ForgotPasswordRequest.fromJson(Map<String, dynamic> json) => _$ForgotPasswordRequestFromJson(json);
  Map<String, dynamic> toJson() => _$ForgotPasswordRequestToJson(this);
  @override
  List<Object?> get props => [email];
}

@JsonSerializable()
class ResetPasswordRequest extends Equatable {
  final String email;
  final String code;
  final String newPassword;
  const ResetPasswordRequest({required this.email, required this.code, required this.newPassword});
  factory ResetPasswordRequest.fromJson(Map<String, dynamic> json) => _$ResetPasswordRequestFromJson(json);
  Map<String, dynamic> toJson() => _$ResetPasswordRequestToJson(this);
  @override
  List<Object?> get props => [email, code, newPassword];
}

@JsonSerializable()
class CustomerAddressDTO extends Equatable {
  final int? id;
  final String? name;
  final String? phoneNumber;
  final String? address;
  final double? latitude;
  final double? longitude;
  final bool? isDefault;
  final String? note;
  const CustomerAddressDTO({this.id,this.name,this.phoneNumber,this.address,this.latitude,this.longitude,this.isDefault,this.note});
  factory CustomerAddressDTO.fromJson(Map<String, dynamic> json) => _$CustomerAddressDTOFromJson(json);
  Map<String, dynamic> toJson() => _$CustomerAddressDTOToJson(this);
  @override
  List<Object?> get props => [id,name,phoneNumber,address,latitude,longitude,isDefault,note];
}

@JsonSerializable()
class CustomerDetailDTO extends Equatable {
  final int? id;
  final int? customerId;
  final String? email;
  final String? fullName;
  final String? phoneNumber;
  final String? point;
  final String? voucher;
  final List<CustomerAddressDTO>? addresses;
  final Map<String, dynamic>? customer; // giữ field nếu BE trả về
  const CustomerDetailDTO({this.id,this.customerId,this.email,this.fullName,this.phoneNumber,this.point,this.voucher,this.addresses,this.customer});
  factory CustomerDetailDTO.fromJson(Map<String, dynamic> json) => _$CustomerDetailDTOFromJson(json);
  Map<String, dynamic> toJson() => _$CustomerDetailDTOToJson(this);
  @override
  List<Object?> get props => [id, customerId, email, fullName, phoneNumber, point, voucher, addresses, customer];
} 