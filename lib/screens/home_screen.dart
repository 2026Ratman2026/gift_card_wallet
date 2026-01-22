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
      body: SafeArea(child: _WalletAnimatedStage()),
    );
  }
}

class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(title: const Text('My Gift Cards'));
  }
}

class _WalletAnimatedStage extends StatefulWidget {
  const _WalletAnimatedStage();

  @override
  State<_WalletAnimatedStage> createState() => _WalletAnimatedStageState();
}

class _WalletAnimatedStageState extends State<_WalletAnimatedStage> {
  int? _focusedIndex;
  bool _isFlipped = false;

  bool get _hasFocus => _focusedIndex != null;

  void _focus(int index) {
    setState(() {
      _focusedIndex = index;
      _isFlipped = false;
    });
  }

  void _collapse() {
    setState(() {
      _focusedIndex = null;
      _isFlipped = false;
    });
  }

  void _toggleFlip() {
    if (!_hasFocus) return;
    setState(() => _isFlipped = !_isFlipped);
  }

  @override
  Widget build(BuildContext context) {
    final cards = sampleCards;

    return WillPopScope(
      onWillPop: () async {
        if (_hasFocus) {
          _collapse();
          return false;
        }
        return true;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Tuning knobs (Apple-feel lives here)
          const cardHeight = 200.0;
          const stackOverlap = 44.0;

          const focusedTop = 12.0; // where the focused card sits
          const bottomPadding = 18.0;
          const condensedGap = 14.0; // tight deck spacing at bottom
          const focusedScaleOthers = 0.965;

          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          // Where to anchor the condensed deck.
          // Place it near the bottom so it feels like Wallet.
          final condensedStartTop =
              height - bottomPadding - cardHeight - ((cards.length - 2).clamp(0, 999) * condensedGap);

          // We need enough stage height so nothing clips.
          final stageHeight = height;

          return Stack(
            children: [
              // Scrim (animates in/out)
              IgnorePointer(
                ignoring: !_hasFocus,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  opacity: _hasFocus ? 1.0 : 0.0,
                  child: _ScrimGestureLayer(
                    onTap: _collapse,
                    onSwipeDown: _collapse,
                  ),
                ),
              ),

              // Cards (single animated stack)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: width,
                    height: stageHeight,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (int i = 0; i < cards.length; i++)
                          _AnimatedCardSlot(
                            index: i,
                            card: cards[i],
                            cardHeight: cardHeight,
                            stackOverlap: stackOverlap,
                            focusedTop: focusedTop,
                            condensedStartTop: condensedStartTop,
                            condensedGap: condensedGap,
                            focusedIndex: _focusedIndex,
                            isFlipped: _hasFocus && _isFlipped && _focusedIndex == i,
                            onTapInStack: () => _focus(i),
                            onTapFocused: _toggleFlip,
                            focusedScaleOthers: focusedScaleOthers,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AnimatedCardSlot extends StatelessWidget {
  final int index;
  final GiftCard card;

  final double cardHeight;
  final double stackOverlap;
  final double focusedTop;

  final double condensedStartTop;
  final double condensedGap;

  final int? focusedIndex;
  final bool isFlipped;

  final VoidCallback onTapInStack;
  final VoidCallback onTapFocused;

  final double focusedScaleOthers;

  const _AnimatedCardSlot({
    required this.index,
    required this.card,
    required this.cardHeight,
    required this.stackOverlap,
    required this.focusedTop,
    required this.condensedStartTop,
    required this.condensedGap,
    required this.focusedIndex,
    required this.isFlipped,
    required this.onTapInStack,
    required this.onTapFocused,
    required this.focusedScaleOthers,
  });

  @override
  Widget build(BuildContext context) {
    final hasFocus = focusedIndex != null;
    final isFocusedCard = focusedIndex == index;

    // Compute target top position
    final double top = !hasFocus
        // Normal stack
        ? index * stackOverlap
        // Focused mode
        : isFocusedCard
            ? focusedTop
            : condensedStartTop + _condensedOrder(index, focusedIndex!) * condensedGap;

    // Visual treatment
    final double scale = !hasFocus
        ? 1.0
        : isFocusedCard
            ? 1.0
            : focusedScaleOthers;

    final double opacity = !hasFocus
        ? 1.0
        : isFocusedCard
            ? 1.0
            : 0.92;

    // Make sure focused card is above others
    final int z = !hasFocus
        ? index
        : isFocusedCard
            ? 999
            : 10 + _condensedOrder(index, focusedIndex!);

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 480),
      curve: Curves.easeOutCubic,
      top: top,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        opacity: opacity,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          scale: scale,
          child: _Z(
            z: z,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (!hasFocus) {
                  onTapInStack();
                } else if (isFocusedCard) {
                  onTapFocused();
                }
              },
              child: isFocusedCard
                  ? FlipCard(
                      isFlipped: isFlipped,
                      front: WalletCard(card: card),
                      back: WalletCardBack(card: card),
                    )
                  : WalletCard(card: card),
            ),
          ),
        ),
      ),
    );
  }

  // Determines where a non-focused card goes in the condensed deck
  // (keeps order stable and avoids gaps).
  int _condensedOrder(int i, int focused) {
    if (i < focused) return i; // cards above focused keep order
    return i - 1; // cards below focused shift up by one slot
  }
}

/// Simple z-order helper: places higher z widgets later in the tree.
class _Z extends StatelessWidget {
  final int z;
  final Widget child;

  const _Z({required this.z, required this.child});

  @override
  Widget build(BuildContext context) => child;
}

class _ScrimGestureLayer extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback onSwipeDown;

  const _ScrimGestureLayer({
    required this.onTap,
    required this.onSwipeDown,
  });

  @override
  Widget build(BuildContext context) {
    double dyTotal = 0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onVerticalDragUpdate: (d) {
      dyTotal += d.delta.dy;

      // Dismiss if user drags far enough in either direction.
      if (dyTotal.abs() > 28) {
        onSwipeDown(); // treat swipe up/down the same: collapse
        dyTotal = 0;
      }
    },
      child: Container(
        color: Colors.black.withOpacity(0.28),
      ),
    );
  }
}