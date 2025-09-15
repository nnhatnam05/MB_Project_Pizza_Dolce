// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AuthRequest _$AuthRequestFromJson(Map<String, dynamic> json) => AuthRequest(
  username: json['username'] as String,
  password: json['password'] as String,
);

Map<String, dynamic> _$AuthRequestToJson(AuthRequest instance) =>
    <String, dynamic>{
      'username': instance.username,
      'password': instance.password,
    };

CustomerLoginRequest _$CustomerLoginRequestFromJson(
  Map<String, dynamic> json,
) => CustomerLoginRequest(
  email: json['email'] as String,
  password: json['password'] as String,
);

Map<String, dynamic> _$CustomerLoginRequestToJson(
  CustomerLoginRequest instance,
) => <String, dynamic>{'email': instance.email, 'password': instance.password};

CustomerLoginResponse _$CustomerLoginResponseFromJson(
  Map<String, dynamic> json,
) => CustomerLoginResponse(token: json['token'] as String);

Map<String, dynamic> _$CustomerLoginResponseToJson(
  CustomerLoginResponse instance,
) => <String, dynamic>{'token': instance.token};

CustomerSignupRequest _$CustomerSignupRequestFromJson(
  Map<String, dynamic> json,
) => CustomerSignupRequest(
  email: json['email'] as String,
  password: json['password'] as String,
  fullName: json['fullName'] as String,
);

Map<String, dynamic> _$CustomerSignupRequestToJson(
  CustomerSignupRequest instance,
) => <String, dynamic>{
  'email': instance.email,
  'password': instance.password,
  'fullName': instance.fullName,
};

CustomerVerifyCodeRequest _$CustomerVerifyCodeRequestFromJson(
  Map<String, dynamic> json,
) => CustomerVerifyCodeRequest(
  email: json['email'] as String,
  fullName: json['fullName'] as String,
  password: json['password'] as String,
  code: json['code'] as String,
);

Map<String, dynamic> _$CustomerVerifyCodeRequestToJson(
  CustomerVerifyCodeRequest instance,
) => <String, dynamic>{
  'email': instance.email,
  'fullName': instance.fullName,
  'password': instance.password,
  'code': instance.code,
};

ForgotPasswordRequest _$ForgotPasswordRequestFromJson(
  Map<String, dynamic> json,
) => ForgotPasswordRequest(email: json['email'] as String);

Map<String, dynamic> _$ForgotPasswordRequestToJson(
  ForgotPasswordRequest instance,
) => <String, dynamic>{'email': instance.email};

ResetPasswordRequest _$ResetPasswordRequestFromJson(
  Map<String, dynamic> json,
) => ResetPasswordRequest(
  email: json['email'] as String,
  code: json['code'] as String,
  newPassword: json['newPassword'] as String,
);

Map<String, dynamic> _$ResetPasswordRequestToJson(
  ResetPasswordRequest instance,
) => <String, dynamic>{
  'email': instance.email,
  'code': instance.code,
  'newPassword': instance.newPassword,
};

CustomerAddressDTO _$CustomerAddressDTOFromJson(Map<String, dynamic> json) =>
    CustomerAddressDTO(
      id: (json['id'] as num?)?.toInt(),
      name: json['name'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      address: json['address'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isDefault: json['isDefault'] as bool?,
      note: json['note'] as String?,
    );

Map<String, dynamic> _$CustomerAddressDTOToJson(CustomerAddressDTO instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'phoneNumber': instance.phoneNumber,
      'address': instance.address,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'isDefault': instance.isDefault,
      'note': instance.note,
    };

CustomerDetailDTO _$CustomerDetailDTOFromJson(Map<String, dynamic> json) =>
    CustomerDetailDTO(
      id: (json['id'] as num?)?.toInt(),
      customerId: (json['customerId'] as num?)?.toInt(),
      email: json['email'] as String?,
      fullName: json['fullName'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      point: json['point'] as String?,
      voucher: json['voucher'] as String?,
      addresses: (json['addresses'] as List<dynamic>?)
          ?.map((e) => CustomerAddressDTO.fromJson(e as Map<String, dynamic>))
          .toList(),
      customer: json['customer'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$CustomerDetailDTOToJson(CustomerDetailDTO instance) =>
    <String, dynamic>{
      'id': instance.id,
      'customerId': instance.customerId,
      'email': instance.email,
      'fullName': instance.fullName,
      'phoneNumber': instance.phoneNumber,
      'point': instance.point,
      'voucher': instance.voucher,
      'addresses': instance.addresses,
      'customer': instance.customer,
    };
