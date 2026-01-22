import 'package:flutter/material.dart';
import '../data/sample_cards.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Gift Cards')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: sampleCards.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final card = sampleCards[index];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card.brandColor.withOpacity(0.35),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white10,
                  child: Text(card.brandName.characters.first.toUpperCase()),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(card.brandName, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('•••• ${card.last4}', style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                Text(
                  '£${card.balance.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}