// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AddressSelectionDTO _$AddressSelectionDTOFromJson(Map<String, dynamic> json) =>
    AddressSelectionDTO(
      addressId: (json['addressId'] as num?)?.toInt(),
      deliveryAddress: json['deliveryAddress'] as String?,
      recipientName: json['recipientName'] as String?,
      recipientPhone: json['recipientPhone'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      note: json['note'] as String?,
    );

Map<String, dynamic> _$AddressSelectionDTOToJson(
  AddressSelectionDTO instance,
) => <String, dynamic>{
  'addressId': instance.addressId,
  'deliveryAddress': instance.deliveryAddress,
  'recipientName': instance.recipientName,
  'recipientPhone': instance.recipientPhone,
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'note': instance.note,
};

FoodOrderItemDTO _$FoodOrderItemDTOFromJson(Map<String, dynamic> json) =>
    FoodOrderItemDTO(
      id: (json['id'] as num).toInt(),
      quantity: (json['quantity'] as num).toInt(),
    );

Map<String, dynamic> _$FoodOrderItemDTOToJson(FoodOrderItemDTO instance) =>
    <String, dynamic>{'id': instance.id, 'quantity': instance.quantity};

OrderRequestDTO _$OrderRequestDTOFromJson(Map<String, dynamic> json) =>
    OrderRequestDTO(
      customerId: (json['customerId'] as num?)?.toInt(),
      foods: (json['foods'] as List<dynamic>)
          .map((e) => FoodOrderItemDTO.fromJson(e as Map<String, dynamic>))
          .toList(),
      note: json['note'] as String?,
      deliveryAddress: AddressSelectionDTO.fromJson(
        json['deliveryAddress'] as Map<String, dynamic>,
      ),
      voucherCode: json['voucherCode'] as String?,
      needInvoice: json['needInvoice'] as bool?,
      tableId: (json['tableId'] as num?)?.toInt(),
    );

Map<String, dynamic> _$OrderRequestDTOToJson(OrderRequestDTO instance) =>
    <String, dynamic>{
      'customerId': instance.customerId,
      'foods': instance.foods,
      'note': instance.note,
      'deliveryAddress': instance.deliveryAddress,
      'voucherCode': instance.voucherCode,
      'needInvoice': instance.needInvoice,
      'tableId': instance.tableId,
    };

FoodSummary _$FoodSummaryFromJson(Map<String, dynamic> json) => FoodSummary(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  price: (json['price'] as num).toDouble(),
  quantity: (json['quantity'] as num?)?.toInt(),
);

Map<String, dynamic> _$FoodSummaryToJson(FoodSummary instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
      'quantity': instance.quantity,
    };

OrderStatusHistory _$OrderStatusHistoryFromJson(Map<String, dynamic> json) =>
    OrderStatusHistory(
      status: json['status'] as String,
      note: json['note'] as String?,
      changedBy: json['changedBy'] as String?,
      changedAt: _dtFromJson(json['changedAt']),
    );

Map<String, dynamic> _$OrderStatusHistoryToJson(OrderStatusHistory instance) =>
    <String, dynamic>{
      'status': instance.status,
      'note': instance.note,
      'changedBy': instance.changedBy,
      'changedAt': _dtToJson(instance.changedAt),
    };

OrderResponseDTO _$OrderResponseDTOFromJson(Map<String, dynamic> json) =>
    OrderResponseDTO(
      id: (json['id'] as num).toInt(),
      orderNumber: json['orderNumber'] as String?,
      status: json['status'] as String,
      confirmStatus: json['confirmStatus'] as String?,
      rejectReason: json['rejectReason'] as String?,
      deliveryStatus: json['deliveryStatus'] as String?,
      deliveryNote: json['deliveryNote'] as String?,
      note: json['note'] as String?,
      totalPrice: (json['totalPrice'] as num).toDouble(),
      voucherCode: json['voucherCode'] as String?,
      voucherDiscount: (json['voucherDiscount'] as num?)?.toDouble(),
      deliveryLatitude: (json['deliveryLatitude'] as num?)?.toDouble(),
      deliveryLongitude: (json['deliveryLongitude'] as num?)?.toDouble(),
      deliveryAddress: json['deliveryAddress'] as String?,
      recipientName: json['recipientName'] as String?,
      recipientPhone: json['recipientPhone'] as String?,
      createdAt: _dtFromJson(json['createdAt']),
      foodList: (json['foodList'] as List<dynamic>?)
          ?.map((e) => FoodSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      statusHistory: (json['statusHistory'] as List<dynamic>?)
          ?.map((e) => OrderStatusHistory.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$OrderResponseDTOToJson(OrderResponseDTO instance) =>
    <String, dynamic>{
      'id': instance.id,
      'orderNumber': instance.orderNumber,
      'status': instance.status,
      'confirmStatus': instance.confirmStatus,
      'rejectReason': instance.rejectReason,
      'deliveryStatus': instance.deliveryStatus,
      'deliveryNote': instance.deliveryNote,
      'note': instance.note,
      'totalPrice': instance.totalPrice,
      'voucherCode': instance.voucherCode,
      'voucherDiscount': instance.voucherDiscount,
      'deliveryLatitude': instance.deliveryLatitude,
      'deliveryLongitude': instance.deliveryLongitude,
      'deliveryAddress': instance.deliveryAddress,
      'recipientName': instance.recipientName,
      'recipientPhone': instance.recipientPhone,
      'createdAt': _dtToJson(instance.createdAt),
      'foodList': instance.foodList,
      'statusHistory': instance.statusHistory,
    };
