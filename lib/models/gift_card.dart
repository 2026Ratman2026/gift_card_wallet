import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class GiftCard {
  final String id;
  final String brandName;
  final String cardNumber;
  final double balance;
  final String? logoUrl;
  final Color brandColor;

  GiftCard({
    String? id,
    required this.brandName,
    required this.cardNumber,
    required this.balance,
    this.logoUrl,
    required this.brandColor,
  }) : id = id ?? const Uuid().v4();

  String get last4 {
    final digits = cardNumber.replaceAll(' ', '');
    if (digits.length <= 4) return digits;
    return digits.substring(digits.length - 4);
  }
}