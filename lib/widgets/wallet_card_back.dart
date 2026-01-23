import 'package:flutter/material.dart';
import '../models/gift_card.dart';

enum CardAction { edit, delete }

class WalletCardBack extends StatelessWidget {
  final GiftCard card;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const WalletCardBack({
    super.key,
    required this.card,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final darker = Color.lerp(card.brandColor, Colors.black, 0.4) ?? card.brandColor;

    return Container(
      height: 200,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
        colors: [darker, card.brandColor],
        stops: const [0.05, 0.95],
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

              // ✅ ⋯ menu moved to BACK (replaces the old settings icon)
              PopupMenuButton<CardAction>(
                icon: const Icon(Icons.more_vert, color: Colors.white70),
                onSelected: (action) {
                  switch (action) {
                    case CardAction.edit:
                      onEdit();
                      break;
                    case CardAction.delete:
                      onDelete();
                      break;
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: CardAction.edit,
                    child: Text('Edit'),
                  ),
                  PopupMenuItem(
                    value: CardAction.delete,
                    child: Text('Delete'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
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