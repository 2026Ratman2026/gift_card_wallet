import 'package:flutter/material.dart';

import '../data/sample_cards.dart';
import '../models/gift_card.dart';
import '../widgets/flip_card.dart';
import '../widgets/wallet_card.dart';
import '../widgets/wallet_card_back.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: _HomeAppBar(),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: _WalletStack(),
        ),
      ),
    );
  }
}

class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('My Gift Cards'),
    );
  }
}

class _WalletStack extends StatefulWidget {
  const _WalletStack();

  @override
  State<_WalletStack> createState() => _WalletStackState();
}

class _WalletStackState extends State<_WalletStack> {
  int? _selectedIndex;
  int? _flippedIndex;

  @override
  Widget build(BuildContext context) {
    final cards = sampleCards;

    const cardHeight = 190.0;
    const overlap = 42.0;
    const compressedGap = 18.0;

    final hasSelection = _selectedIndex != null;

    // When selected, we compress the stack so it feels "focused"
    final stackHeight = hasSelection
        ? cardHeight + (cards.length - 1) * compressedGap + 90
        : cardHeight + (cards.length - 1) * overlap + 40;

    return SingleChildScrollView(
      physics: hasSelection ? const NeverScrollableScrollPhysics() : null,
      child: SizedBox(
        height: stackHeight,
        child: Stack(
          children: [
            for (int i = 0; i < cards.length; i++)
              _buildCard(
                index: i,
                card: cards[i],
                cardHeight: cardHeight,
                overlap: overlap,
                compressedGap: compressedGap,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({
     required int index,
      required GiftCard card,
      required double cardHeight,
      required double overlap,
      required double compressedGap,
    }) {
      final bool hasSelection = _selectedIndex != null;
      final bool selected = _selectedIndex == index;
      final bool hasFlip = _flippedIndex != null;
    // If selected card: bring to top (0)
    // If not selected: compress below
    final double top = !hasSelection
    ? index * overlap
    : hasFlip
        ? selected
            ? 0.0
            : cardHeight + 32
        : selected
            ? 0.0
            : (index + 1) * compressedGap + (cardHeight * 0.28);

    final double scale = selected ? 1.0 : (hasSelection ? 0.985 : 1.0);
    final double opacity = selected
    ? 1.0
    : hasFlip
        ? 0.0
        : (hasSelection ? 0.88 : 1.0);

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
          curve: Curves.easeOutCubic,
          scale: scale,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() {
                if (_selectedIndex == index) {
                  // If already selected: flip/unflip
                  _flippedIndex = (_flippedIndex == index) ? null : index;
                } else {
                  // Select the card first; ensure others are not flipped
                  _selectedIndex = index;
                  _flippedIndex = null;
                }
              });
            },
            onLongPress: () {
              // Long-press anywhere to close selection (handy while testing)
              setState(() {
                _selectedIndex = null;
                _flippedIndex = null;
              });
            },
            child: FlipCard(
              isFlipped: _flippedIndex == index,
              front: WalletCard(card: card),
              back: WalletCardBack(card: card),
            ),
          ),
        ),
      ),
    );
  }
}