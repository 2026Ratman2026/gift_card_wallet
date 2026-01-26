import 'dart:async';

import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';

import '../models/gift_card.dart';
import '../widgets/wallet_card.dart';
import 'package:flutter/services.dart';

class AddCardSheet extends StatefulWidget {
  /// If provided, the sheet will open in "edit" mode and prefill all fields.
  final GiftCard? existingCard;

  const AddCardSheet({
    super.key,
    this.existingCard,
  });

  @override
  State<AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<AddCardSheet> {
  final _formKey = GlobalKey<FormState>();

  final _brandCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _logoUrlCtrl = TextEditingController();

  // Logo colour detection state
  static const Color _neutralPreview = Color(0xFF2C2C2E);
  Color? _detectedColor;
  bool _detectingColor = false;

  Timer? _logoDebounce;
  String _lastLogoUrl = '';

  @override
  void initState() {
    super.initState();

    // Prefill if editing
    final existing = widget.existingCard;
    if (existing != null) {
      _brandCtrl.text = existing.brandName;
      _numberCtrl.text = existing.cardNumber;
      _balanceCtrl.text = existing.balance.toStringAsFixed(2);
      _logoUrlCtrl.text = (existing.logoUrl ?? '');
      _detectedColor = existing.brandColor;
      _lastLogoUrl = _logoUrlCtrl.text.trim();
    }

    // Debounced colour detection as the logo URL changes
    _logoUrlCtrl.addListener(() {
      final url = _logoUrlCtrl.text.trim();

      _logoDebounce?.cancel();
      _logoDebounce = Timer(const Duration(milliseconds: 450), () {
        _maybeDetectLogoColor(url);
      });
    });
  }

  @override
  void dispose() {
    _logoDebounce?.cancel();
    _brandCtrl.dispose();
    _numberCtrl.dispose();
    _balanceCtrl.dispose();
    _logoUrlCtrl.dispose();
    super.dispose();
  }

String _normalizedNumber(String raw) {
  // Keep letters + numbers, keep single spaces, uppercase for consistency
  final cleaned = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 ]'), '');
  return cleaned.trim().replaceAll(RegExp(r'\s+'), ' ');
}

  bool _looksLikeHttpUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  Future<void> _maybeDetectLogoColor(String url) async {
    // If cleared, reset to neutral
    if (url.isEmpty) {
      if (!mounted) return;
      setState(() {
        _detectedColor = widget.existingCard?.brandColor; // keep existing in edit mode
        _detectingColor = false;
        _lastLogoUrl = '';
      });
      return;
    }

    // Avoid re-detecting same URL
    if (url == _lastLogoUrl) return;

    // Basic sanity check
    if (!_looksLikeHttpUrl(url)) return;

    if (!mounted) return;
    setState(() {
      _detectingColor = true;
      _lastLogoUrl = url;
    });

    try {
      final provider = NetworkImage(url);

      final palette = await PaletteGenerator.fromImageProvider(
        provider,
        maximumColorCount: 16,
      );

      final color =
          palette.dominantColor?.color ??
          palette.vibrantColor?.color ??
          palette.darkVibrantColor?.color ??
          palette.lightVibrantColor?.color;

      if (!mounted) return;
      setState(() {
        _detectedColor = color;
        _detectingColor = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _detectedColor = widget.existingCard?.brandColor;
        _detectingColor = false;
      });
    }
  }

  GiftCard _previewCard(Color color) {
    final brand = _brandCtrl.text.trim();
    final numberRaw = _numberCtrl.text.trim();
    final balanceRaw = _balanceCtrl.text.trim();
    final logoUrl = _logoUrlCtrl.text.trim();

    return GiftCard(
      brandName: brand.isEmpty ? 'Brand name' : brand,
      cardNumber: numberRaw.isEmpty ? '•••• •••• •••• ••••' : _normalizedNumber(numberRaw),
      balance: double.tryParse(balanceRaw) ?? 0,
      logoUrl: logoUrl.isEmpty ? null : logoUrl,
      // Preview stays neutral until a logo colour is detected (or existing colour in edit mode)
      brandColor: color,
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final brand = _brandCtrl.text.trim();
    final number = _normalizedNumber(_numberCtrl.text.trim());
    final balance = double.parse(_balanceCtrl.text.trim());
    final logoUrl = _logoUrlCtrl.text.trim();

    // IMPORTANT: cardNumber is your "ID" in MVP, so in edit mode we keep it locked (readOnly).
    // We still use whatever is in the controller (it will match the original).
    Navigator.of(context).pop(
      GiftCard(
        brandName: brand,
        cardNumber: number,
        balance: balance,
        logoUrl: logoUrl.isEmpty ? null : logoUrl,
        // Save detected colour if available; otherwise keep neutral (or existing colour when editing).
        brandColor: _detectedColor ?? widget.existingCard?.brandColor ?? _neutralPreview,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existingCard != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  isEdit ? 'Edit card' : 'Add to Wallet',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 16),

                // Live card preview (text updates immediately; colour animates only when detected)
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _brandCtrl,
                    _numberCtrl,
                    _balanceCtrl,
                    _logoUrlCtrl,
                  ]),
                  builder: (_, __) {
                    // Keep neutral while typing; only change when detected (or existing colour in edit mode)
                    final target =
                        _detectedColor ?? (isEdit ? (widget.existingCard?.brandColor ?? _neutralPreview) : _neutralPreview);

                    return TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: target),
                      duration: const Duration(milliseconds: 420),
                      curve: Curves.easeOutCubic,
                      builder: (context, animatedColor, child) {
                        final preview = _previewCard(animatedColor ?? _neutralPreview);

                        return Transform.scale(
                          scale: 0.92,
                          child: Stack(
                            children: [
                              WalletCard(card: preview),
                              if (_detectingColor)
                                const Positioned(
                                  right: 18,
                                  top: 18,
                                  child: SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 20),

                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _Field(
                        label: 'Brand',
                        controller: _brandCtrl,
                        textInputAction: TextInputAction.next,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      const SizedBox(height: 14),
                      _Field(
                        label: 'Card number',
                        controller: _numberCtrl,
                        keyboardType: TextInputType.text,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        readOnly: isEdit, // stays locked if editing (unique ID)
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 ]')),
                        ],
                        validator: (v) {
                          final s = (v ?? '').trim();
                          if (s.length < 4) return 'Enter at least 4 characters';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _Field(
                        label: 'Balance (£)',
                        controller: _balanceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          final parsed = double.tryParse((v ?? '').trim());
                          if (parsed == null) return 'Invalid';
                          if (parsed < 0) return 'Can’t be negative';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _Field(
                        label: 'Logo URL (optional)',
                        controller: _logoUrlCtrl,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        validator: (v) {
                          final url = (v ?? '').trim();
                          if (url.isEmpty) return null;
                          return _looksLikeHttpUrl(url) ? null : 'Invalid URL';
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submit,
                    child: Text(isEdit ? 'Save changes' : 'Add to Wallet'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final bool readOnly;

  // ✅ add these
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;

  const _Field({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.readOnly = false,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      textCapitalization: textCapitalization, // ✅ pass through
      inputFormatters: inputFormatters,       // ✅ pass through
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
    );
  }
}