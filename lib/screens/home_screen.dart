import 'package:flutter/material.dart';
import '../data/sample_cards.dart';
import '../widgets/wallet_card.dart';
import '../models/gift_card.dart';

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

class _WalletStack extends StatefulWidget {
  @override
  State<_WalletStack> createState() => _WalletStackState();
}

class _WalletStackState extends State<_WalletStack> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final cards = sampleCards;
    const cardHeight = 190.0;
    const overlap = 42.0;

    final isExpanded = _selectedIndex != null;
    final stackHeight = isExpanded
        ? cardHeight * 1.25 + (cards.length - 1) * 18
        : cardHeight + (cards.length - 1) * overlap;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: SingleChildScrollView(
        physics: isExpanded ? const NeverScrollableScrollPhysics() : null,
        child: SizedBox(
          height: stackHeight,
          child: Stack(
            children: [
              for (int i = 0; i < cards.length; i++)
                _buildCard(
                  index: i,
                  cardHeight: cardHeight,
                  overlap: overlap,
                  cardCount: cards.length,
                  card: cards[i],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({
    required int index,
    required double cardHeight,
    required double overlap,
    required int cardCount,
    required GiftCard card,
  }) {
    final selected = _selectedIndex == index;
    final hasSelection = _selectedIndex != null;

    // When nothing selected: normal overlap stack
    // When selected: selected card moves to top, others compress below
    final top = !hasSelection
        ? index * overlap
        : selected
            ? 0.0
            : (index < _selectedIndex! ? (index + 1) * 18.0 : (index + 1) * 18.0 + cardHeight * 0.30);

    final scale = selected ? 1.0 : (hasSelection ? 0.98 : 1.0);
    final opacity = selected ? 1.0 : (hasSelection ? 0.88 : 1.0);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      top: top,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: opacity,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 280),
          scale: scale,
          curve: Curves.easeOutCubic,
          child: GestureDetector(
            onTap: () {
              setState(() {
                // tap selected card again to close
                _selectedIndex = selected ? null : index;
              });
            },
            child: WalletCard(card: card),
          ),
        ),
      ),
    );
  }
}