import 'package:flutter/material.dart';
import '../models/gift_card.dart';

class WalletCardBack extends StatelessWidget {
  final GiftCard card;

  const WalletCardBack({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    final darker = Color.lerp(card.brandColor, Colors.black, 0.35) ?? card.brandColor;

    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [darker, card.brandColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  card.brandName,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.settings, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Card number', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          SelectableText(
            card.cardNumber,
            style: const TextStyle(fontSize: 18, letterSpacing: 1.1),
          ),
          const Spacer(),
          const Text('Balance', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text(
            '£${card.balance.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}