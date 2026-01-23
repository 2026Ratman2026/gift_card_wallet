import 'package:flutter/material.dart';

import '../data/local_store.dart';
import '../data/sample_cards.dart';
import '../models/gift_card.dart';
import '../widgets/flip_card.dart';
import '../widgets/wallet_card.dart';
import '../widgets/wallet_card_back.dart';
import 'add_card_sheet.dart';
import '../data/brand_store.dart';

const Color kAddActionBackground = Color(0xFFE5E5EA); // same as header pill
const Color kAddActionForeground = Color(0xFF1C1C1E); // dark text/icon

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late List<GiftCard> _cards;

  // We keep a key so we can tell the stage to focus a newly added/edited card.
  final GlobalKey<_WalletAnimatedStageState> _stageKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _cards = [];
    _loadCards();
  }

  Future<void> _loadCards() async {
    final saved = await LocalStore.loadCards();

    setState(() {
      _cards = saved.isNotEmpty ? saved : List<GiftCard>.from(sampleCards);
    });
  }

  Future<void> _openAddCard() async {
    final card = await showModalBottomSheet<GiftCard>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => const AddCardSheet(),
    );

    if (card == null) return;

    // Prevent duplicates by card number (unique ID)
    final exists = _cards.any((c) => c.cardNumber == card.cardNumber);
    if (exists) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A card with that number already exists.')),
      );
      return;
    }

    setState(() {
      _cards.insert(0, card);
    });

    await LocalStore.saveCards(_cards);
    await BrandStore.upsertFromCard(card);

    // Focus the newly added card.
    _stageKey.currentState?.focusCardNumber(card.cardNumber);
  }

  Future<void> _editCard(GiftCard existing) async {
    final updated = await showModalBottomSheet<GiftCard>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => AddCardSheet(existingCard: existing),
    );

    if (updated == null) return;

    setState(() {
      final idx = _cards.indexWhere((c) => c.cardNumber == existing.cardNumber);
      if (idx != -1) {
        _cards[idx] = updated;
      }
    });

    await LocalStore.saveCards(_cards);
    await BrandStore.upsertFromCard(updated);

    // Keep focus on the edited card after saving.
    _stageKey.currentState?.focusCardNumber(existing.cardNumber);
  }

  Future<void> _deleteCard(GiftCard card) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Delete card?'),
          content: const Text('This will remove the card from your wallet.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    setState(() {
      _cards.removeWhere((c) => c.cardNumber == card.cardNumber);
    });

    await LocalStore.saveCards(_cards);

    // Collapse focus if we deleted the focused card.
    _stageKey.currentState?.collapseIfFocusedCard(card.cardNumber);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _HomeAppBar(onAdd: _openAddCard),
      body: SafeArea(
        child: _cards.isEmpty
            ? _EmptyWalletState(onAdd: _openAddCard)
            : _WalletAnimatedStage(
                key: _stageKey,
                cards: _cards,
                onEditCard: _editCard,
                onDeleteCard: _deleteCard,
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
    const pillBackground = kAddActionBackground;
    const iconColor = kAddActionForeground;

    return AppBar(
      title: const Text(
        'Gift Cards',
        style: TextStyle(
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
          fontSize: 28,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: _PillAddButton(
            onTap: onAdd,
            pillBackground: pillBackground,
            iconColor: iconColor,
          ),
        ),
      ],
    );
  }
}

class _PillAddButton extends StatefulWidget {
  final VoidCallback onTap;
  final Color pillBackground;
  final Color iconColor;

  const _PillAddButton({
    required this.onTap,
    required this.pillBackground,
    required this.iconColor,
  });

  @override
  State<_PillAddButton> createState() => _PillAddButtonState();
}

class _PillAddButtonState extends State<_PillAddButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final pressedColor =
        Color.lerp(widget.pillBackground, Colors.black, 0.08) ?? widget.pillBackground;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: _pressed ? pressedColor : widget.pillBackground,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(Icons.add, size: 20, color: widget.iconColor),
        ),
      ),
    );
  }
}

class _WalletAnimatedStage extends StatefulWidget {
  final List<GiftCard> cards;
  final Future<void> Function(GiftCard card) onEditCard;
  final Future<void> Function(GiftCard card) onDeleteCard;

  const _WalletAnimatedStage({
    super.key,
    required this.cards,
    required this.onEditCard,
    required this.onDeleteCard,
  });

  @override
  State<_WalletAnimatedStage> createState() => _WalletAnimatedStageState();
}

class _WalletAnimatedStageState extends State<_WalletAnimatedStage> {
  int? _focusedIndex;
  bool _isFlipped = false;

  bool get _hasFocus => _focusedIndex != null;

  void focusCardNumber(String cardNumber) {
    final idx = widget.cards.indexWhere((c) => c.cardNumber == cardNumber);
    if (idx == -1) return;
    setState(() {
      _focusedIndex = idx;
      _isFlipped = false;
    });
  }

  void collapseIfFocusedCard(String cardNumber) {
    final idx = widget.cards.indexWhere((c) => c.cardNumber == cardNumber);
    if (idx == -1) return;
    if (_focusedIndex == idx) {
      _collapse();
    } else {
      if (_focusedIndex != null && _focusedIndex! >= widget.cards.length) {
        _collapse();
      }
    }
  }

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
                          onEdit: widget.onEditCard,
                          onDelete: widget.onDeleteCard,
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

  final Future<void> Function(GiftCard card) onEdit;
  final Future<void> Function(GiftCard card) onDelete;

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
    required this.onEdit,
    required this.onDelete,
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
                    back: WalletCardBack(
                      card: card,
                      onEdit: () => onEdit(card),
                      onDelete: () => onDelete(card),
                    ),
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

class _EmptyWalletState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyWalletState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.credit_card,
              size: 56,
              color: Colors.white.withOpacity(0.35),
            ),
            const SizedBox(height: 20),
            const Text(
              'No gift cards yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first gift card to get started.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: onAdd,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: kAddActionBackground,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 18, color: kAddActionForeground),
                    const SizedBox(width: 8),
                    Text(
                      'Add gift card',
                      style: TextStyle(
                        color: kAddActionForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}