import 'package:flutter/material.dart';

import '../data/sample_cards.dart';
import '../models/gift_card.dart';
import '../widgets/flip_card.dart';
import '../widgets/wallet_card.dart';
import '../widgets/wallet_card_back.dart';
import 'add_card_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final List<GiftCard> _cards;

  // We keep a key so we can tell the stage to focus a newly added card.
  final GlobalKey<_WalletAnimatedStageState> _stageKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _cards = List<GiftCard>.from(sampleCards); // start with your templates
  }

  Future<void> _openAddCard() async {
    final card = await showModalBottomSheet<GiftCard>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const AddCardSheet(),
    );

    if (card == null) return;

    setState(() {
      _cards.insert(0, card);
    });

    // Focus the newly added card.
    _stageKey.currentState?.focusIndex(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _HomeAppBar(onAdd: _openAddCard),
      body: SafeArea(
        child: _WalletAnimatedStage(
          key: _stageKey,
          cards: _cards,
        ),
      ),
    );
  }
}

class _HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _HomeAppBar({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Adjust these if you tweak your dark theme later
    const pillBackground = Color(0xFFE5E5EA); // iOS-style light grey
    const iconColor = Color(0xFF1C1C1E); // dark grey / near-black

    return AppBar(
      title: const Text('My Gift Cards'),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: _PillAddButton(onTap: onAdd),
        ),
      ],
    );
  }
}

class _PillAddButton extends StatefulWidget {
  final VoidCallback onTap;

  const _PillAddButton({required this.onTap});

  @override
  State<_PillAddButton> createState() => _PillAddButtonState();
}

class _PillAddButtonState extends State<_PillAddButton> {
  bool _pressed = false;

  static const _pillColor = Color(0xFFE5E5EA);
  static const _pillColorPressed = Color(0xFFD1D1D6); // slightly darker
  static const _iconColor = Color(0xFF1C1C1E);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: _pressed ? _pillColorPressed : _pillColor,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Icon(
            Icons.add,
            size: 20,
            color: _iconColor,
          ),
        ),
      ),
    );
  }
}

class _WalletAnimatedStage extends StatefulWidget {
  final List<GiftCard> cards;

  const _WalletAnimatedStage({super.key, required this.cards});

  @override
  State<_WalletAnimatedStage> createState() => _WalletAnimatedStageState();
}

class _WalletAnimatedStageState extends State<_WalletAnimatedStage> {
  int? _focusedIndex;
  bool _isFlipped = false;

  bool get _hasFocus => _focusedIndex != null;

  // Allows parent to focus a card (used after adding a new card).
  void focusIndex(int index) {
    if (index < 0 || index >= widget.cards.length) return;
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
    final cards = widget.cards;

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
          // Motion tuning knobs
          const motionDuration = Duration(milliseconds: 480);
          const fadeDuration = Duration(milliseconds: 240);

          const cardHeight = 200.0;
          const stackOverlap = 44.0;

          const focusedTop = 12.0;
          const bottomPadding = 18.0;
          const condensedGap = 14.0;
          const focusedScaleOthers = 0.965;

          final height = constraints.maxHeight;

          final condensedStartTop = height -
              bottomPadding -
              cardHeight -
              ((cards.length - 2).clamp(0, 999) * condensedGap);

          return Stack(
            children: [
              // Scrim (tap/swipe up/down to dismiss)
              IgnorePointer(
                ignoring: !_hasFocus,
                child: AnimatedOpacity(
                  duration: fadeDuration,
                  curve: Curves.easeOutCubic,
                  opacity: _hasFocus ? 1.0 : 0.0,
                  child: _ScrimGestureLayer(
                    onTap: _collapse,
                    onSwipeDismiss: _collapse,
                  ),
                ),
              ),

              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(16),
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
                          motionDuration: motionDuration,
                          fadeDuration: fadeDuration,
                          onTapInStack: () => focusIndex(i),
                          onTapFocused: _toggleFlip,
                          focusedScaleOthers: focusedScaleOthers,
                        ),
                    ],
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

  final Duration motionDuration;
  final Duration fadeDuration;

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
    required this.motionDuration,
    required this.fadeDuration,
    required this.onTapInStack,
    required this.onTapFocused,
    required this.focusedScaleOthers,
  });

  @override
  Widget build(BuildContext context) {
    final hasFocus = focusedIndex != null;
    final isFocusedCard = focusedIndex == index;

    final double top = !hasFocus
        ? index * stackOverlap
        : isFocusedCard
            ? focusedTop
            : condensedStartTop + _condensedOrder(index, focusedIndex!) * condensedGap;

    final double scale = !hasFocus
        ? 1.0
        : isFocusedCard
            ? 1.0
            : focusedScaleOthers;

    // You said you prefer solid look: keep opacity constant.
    const double opacity = 1.0;

    return AnimatedPositioned(
      duration: motionDuration,
      curve: Curves.easeOutCubic,
      top: top,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        duration: fadeDuration,
        curve: Curves.easeOutCubic,
        opacity: opacity,
        child: AnimatedScale(
          duration: motionDuration,
          curve: Curves.easeOutCubic,
          scale: scale,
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
    );
  }

  int _condensedOrder(int i, int focused) {
    if (i < focused) return i;
    return i - 1;
  }
}

class _ScrimGestureLayer extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback onSwipeDismiss;

  const _ScrimGestureLayer({
    required this.onTap,
    required this.onSwipeDismiss,
  });

  @override
  Widget build(BuildContext context) {
    double dyTotal = 0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onVerticalDragUpdate: (d) {
        dyTotal += d.delta.dy;
        // Dismiss on swipe up or down once it passes threshold.
        if (dyTotal.abs() > 28) {
          onSwipeDismiss();
          dyTotal = 0;
        }
      },
      child: Container(
        color: Colors.black.withOpacity(0.28),
      ),
    );
  }
}