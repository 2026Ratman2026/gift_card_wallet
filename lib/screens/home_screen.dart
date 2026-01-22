import 'package:flutter/material.dart';
import '../data/sample_cards.dart';
import '../widgets/wallet_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Gift Cards')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _WalletStack(),
        ),
      ),
    );
  }
}

class _WalletStack extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cards = sampleCards;
    const cardHeight = 190.0;
    const overlap = 42.0;

    final stackHeight = cardHeight + (cards.length - 1) * overlap;

    return SingleChildScrollView(
      child: SizedBox(
        height: stackHeight,
        child: Stack(
          children: [
            for (int i = 0; i < cards.length; i++)
              Positioned(
                top: i * overlap,
                left: 0,
                right: 0,
                child: WalletCard(card: cards[i]),
              ),
          ],
        ),
      ),
    );
  }
}