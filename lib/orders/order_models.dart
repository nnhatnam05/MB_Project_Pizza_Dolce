import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'order_models.g.dart';

DateTime? _dtFromJson(Object? v) {
  if (v == null) return null;
  if (v is int) {
    // epoch millis
    return DateTime.fromMillisecondsSinceEpoch(v);
  }
  if (v is String) {
    try {
      return DateTime.parse(v);
    } catch (_) {
      try {
        // Try replace space with T
        return DateTime.parse(v.replaceFirst(' ', 'T'));
      } catch (_) {
        return null;
      }
    }
  }
  return null;
}

String? _dtToJson(DateTime? d) => d?.toIso8601String();

@JsonSerializable()
class AddressSelectionDTO extends Equatable {
  final int? addressId;
  final String? deliveryAddress;
  final String? recipientName;
  final String? recipientPhone;
  final double? latitude;
  final double? longitude;
  final String? note;
  const AddressSelectionDTO({this.addressId,this.deliveryAddress,this.recipientName,this.recipientPhone,this.latitude,this.longitude,this.note});
  factory AddressSelectionDTO.fromJson(Map<String, dynamic> json) => _$AddressSelectionDTOFromJson(json);
  Map<String, dynamic> toJson() => _$AddressSelectionDTOToJson(this);
  @override
  List<Object?> get props => [addressId, deliveryAddress, recipientName, recipientPhone, latitude, longitude, note];
}

@JsonSerializable()
class FoodOrderItemDTO extends Equatable {
  final int id;
  final int quantity;
  const FoodOrderItemDTO({required this.id, required this.quantity});
  factory FoodOrderItemDTO.fromJson(Map<String, dynamic> json) => _$FoodOrderItemDTOFromJson(json);
  Map<String, dynamic> toJson() => _$FoodOrderItemDTOToJson(this);
  @override
  List<Object?> get props => [id, quantity];
}

@JsonSerializable()
class OrderRequestDTO extends Equatable {
  final int? customerId;
  final List<FoodOrderItemDTO> foods;
  final String? note;
  final AddressSelectionDTO deliveryAddress;
  final String? voucherCode;
  final bool? needInvoice;
  final int? tableId;
  const OrderRequestDTO({this.customerId,required this.foods,this.note,required this.deliveryAddress,this.voucherCode,this.needInvoice,this.tableId});
  factory OrderRequestDTO.fromJson(Map<String, dynamic> json) => _$OrderRequestDTOFromJson(json);
  Map<String, dynamic> toJson() => _$OrderRequestDTOToJson(this);
  @override
  List<Object?> get props => [customerId, foods, note, deliveryAddress, voucherCode, needInvoice, tableId];
}

@JsonSerializable()
class FoodSummary extends Equatable {
  final int id;
  final String name;
  final double price;
  final int? quantity; // quantity from orderFood
  const FoodSummary({required this.id,required this.name,required this.price,this.quantity});
  factory FoodSummary.fromJson(Map<String, dynamic> json) => _$FoodSummaryFromJson(json);
  Map<String, dynamic> toJson() => _$FoodSummaryToJson(this);
  @override
  List<Object?> get props => [id, name, price, quantity];
}

@JsonSerializable()
class OrderStatusHistory extends Equatable {
  final String status;
  final String? note;
  final String? changedBy;
  @JsonKey(fromJson: _dtFromJson, toJson: _dtToJson)
  final DateTime? changedAt;
  const OrderStatusHistory({required this.status,this.note,this.changedBy,this.changedAt});
  factory OrderStatusHistory.fromJson(Map<String, dynamic> json) => _$OrderStatusHistoryFromJson(json);
  Map<String, dynamic> toJson() => _$OrderStatusHistoryToJson(this);
  @override
  List<Object?> get props => [status, note, changedBy, changedAt];
}

@JsonSerializable()
class OrderResponseDTO extends Equatable {
  final int id;
  final String? orderNumber;
  final String status;
  final String? confirmStatus;
  final String? rejectReason;
  final String? deliveryStatus;
  final String? deliveryNote;
  final String? note;
  final double totalPrice;
  final String? voucherCode;
  final double? voucherDiscount;
  final String? paymentMethod;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final String? deliveryAddress;
  final String? recipientName;
  final String? recipientPhone;
  @JsonKey(fromJson: _dtFromJson, toJson: _dtToJson)
  final DateTime? createdAt;
  final List<FoodSummary>? foodList;
  final List<OrderStatusHistory>? statusHistory;
  const OrderResponseDTO({
    required this.id,
    this.orderNumber,
    required this.status,
    this.confirmStatus,
    this.rejectReason,
    this.deliveryStatus,
    this.deliveryNote,
    this.note,
    required this.totalPrice,
    this.voucherCode,
    this.voucherDiscount,
    this.paymentMethod,
    this.deliveryLatitude,
    this.deliveryLongitude,
    this.deliveryAddress,
    this.recipientName,
    this.recipientPhone,
    this.createdAt,
    this.foodList,
    this.statusHistory,
  });
  factory OrderResponseDTO.fromJson(Map<String, dynamic> json) => _$OrderResponseDTOFromJson(json);
  Map<String, dynamic> toJson() => _$OrderResponseDTOToJson(this);
  @override
  List<Object?> get props => [id, orderNumber, status, confirmStatus, rejectReason, deliveryStatus, deliveryNote, note, totalPrice, voucherCode, voucherDiscount, deliveryLatitude, deliveryLongitude, deliveryAddress, recipientName, recipientPhone, createdAt, foodList, statusHistory];
}