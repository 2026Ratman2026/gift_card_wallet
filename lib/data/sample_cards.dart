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
  GiftCard(
  id: '3',
  brandName: 'Apple',
  cardNumber: '1111 2222 3333 1098',
  balance: 120.00,
  brandColor: Color(0xFF1C1C1E),
  logoUrl: 'https://upload.wikimedia.org/wikipedia/commons/f/fa/Apple_logo_black.svg',
),
];