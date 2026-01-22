import 'package:flutter/material.dart';
import '../models/gift_card.dart';

final sampleCards = <GiftCard>[
  GiftCard(
    brandName: 'Amazon',
    cardNumber: '1234 5678 9012 3456',
    balance: 50.00,
    logoUrl: 'https://logo.clearbit.com/amazon.com',
    brandColor: Colors.orange,
  ),
  GiftCard(
    brandName: 'Starbucks',
    cardNumber: '9876 5432 1098 7654',
    balance: 25.00,
    logoUrl: 'https://logo.clearbit.com/starbucks.com',
    brandColor: Colors.green,
  ),
];