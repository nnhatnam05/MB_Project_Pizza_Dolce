import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'food_models.g.dart';

@JsonSerializable()
class Food extends Equatable {
  final int id;
  final String name;
  final double price;
  final String? description;
  final String? type;
  final String? status;
  final String? imageUrl;

  const Food({
    required this.id,
    required this.name,
    required this.price,
    this.description,
    this.type,
    this.status,
    this.imageUrl,
  });

  factory Food.fromJson(Map<String, dynamic> json) => _$FoodFromJson(json);
  Map<String, dynamic> toJson() => _$FoodToJson(this);

  @override
  List<Object?> get props => [id, name, price, description, type, status, imageUrl];
} 