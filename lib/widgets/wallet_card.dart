import 'package:flutter/material.dart';
import '../models/gift_card.dart';

class WalletCard extends StatelessWidget {
  final GiftCard card;

  const WalletCard({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    final darker = Color.lerp(card.brandColor, Colors.black, 0.35) ?? card.brandColor;

    return Container(
      height: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [card.brandColor, darker],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 16,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: brand + placeholder for options later
          Row(
            children: [
              Expanded(
                child: Text(
                  card.brandName,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.more_horiz, color: Colors.white70),
            ],
          ),
          const Spacer(),
          Text(
            '•••• ${card.last4}',
            style: const TextStyle(fontSize: 16, letterSpacing: 1.2, color: Colors.white70),
          ),
          const SizedBox(height: 8),
          Text(
            '£${card.balance.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}