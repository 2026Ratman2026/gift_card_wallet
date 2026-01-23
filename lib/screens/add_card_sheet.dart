import 'dart:async';

import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';

import '../data/brand_store.dart';
import '../models/gift_card.dart';
import '../widgets/wallet_card.dart';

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

  static const Color _neutralPreview = Color(0xFF2C2C2E);
  Color? _detectedColor;
  bool _detectingColor = false;

  Timer? _logoDebounce;
  String _lastLogoUrl = '';

  Map<String, BrandProfile> _brands = {};
  bool _brandsLoaded = false;

  @override
  void initState() {
    super.initState();

    final existing = widget.existingCard;
    if (existing != null) {
      _brandCtrl.text = existing.brandName;
      _numberCtrl.text = existing.cardNumber;
      _balanceCtrl.text = existing.balance.toStringAsFixed(2);
      _logoUrlCtrl.text = (existing.logoUrl ?? '');
      _detectedColor = existing.brandColor;
      _lastLogoUrl = _logoUrlCtrl.text.trim();
    }

    _loadBrands();

    _logoUrlCtrl.addListener(() {
      final url = _logoUrlCtrl.text.trim();

      _logoDebounce?.cancel();
      _logoDebounce = Timer(const Duration(milliseconds: 450), () {
        _maybeDetectLogoColor(url);
      });
    });
  }

  Future<void> _loadBrands() async {
    final brands = await BrandStore.loadAll();
    if (!mounted) return;
    setState(() {
      _brands = brands;
      _brandsLoaded = true;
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
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i != 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  bool _looksLikeHttpUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  Future<void> _maybeDetectLogoColor(String url) async {
    if (url.isEmpty) {
      if (!mounted) return;
      setState(() {
        _detectedColor = widget.existingCard?.brandColor;
        _detectingColor = false;
        _lastLogoUrl = '';
      });
      return;
    }

    if (url == _lastLogoUrl) return;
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
      brandColor: color,
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final brand = _brandCtrl.text.trim();
    final number = _normalizedNumber(_numberCtrl.text.trim());
    final balance = double.parse(_balanceCtrl.text.trim());
    final logoUrl = _logoUrlCtrl.text.trim();

    Navigator.of(context).pop(
      GiftCard(
        id: widget.existingCard?.id, // keep stable id if editing
        brandName: brand,
        cardNumber: number,
        balance: balance,
        logoUrl: logoUrl.isEmpty ? null : logoUrl,
        brandColor: _detectedColor ?? widget.existingCard?.brandColor ?? _neutralPreview,
      ),
    );
  }

  void _onBrandSelected(String brand) {
    final profile = _brands[brand.trim()];
    setState(() {
      _brandCtrl.text = brand;
      if (profile != null) {
        // Always overwrite with most recent saved brand settings (predictable)
        _logoUrlCtrl.text = profile.logoUrl;
        _detectedColor = profile.brandColor ?? _detectedColor;
        _lastLogoUrl = profile.logoUrl.trim();
      }
    });

    // If we have a logo url, ensure detection runs (in case color was not stored)
    final url = _logoUrlCtrl.text.trim();
    if (url.isNotEmpty) {
      _maybeDetectLogoColor(url);
    }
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

                AnimatedBuilder(
                  animation: Listenable.merge([
                    _brandCtrl,
                    _numberCtrl,
                    _balanceCtrl,
                    _logoUrlCtrl,
                  ]),
                  builder: (_, __) {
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
                      _BrandAutocompleteField(
                        controller: _brandCtrl,
                        enabled: _brandsLoaded,
                        brands: _brands.keys.toList()..sort(),
                        onSelected: _onBrandSelected,
                      ),
                      const SizedBox(height: 14),

                      _Field(
                        label: 'Card number',
                        controller: _numberCtrl,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        readOnly: isEdit,
                        validator: (v) {
                          final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                          if (digits.length < 4) return 'Enter at least 4 digits';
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

class _BrandAutocompleteField extends StatelessWidget {
  final TextEditingController controller;
  final List<String> brands;
  final ValueChanged<String> onSelected;
  final bool enabled;

  const _BrandAutocompleteField({
    required this.controller,
    required this.brands,
    required this.onSelected,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      optionsBuilder: (TextEditingValue v) {
        final q = v.text.trim().toLowerCase();
        if (q.isEmpty) return const Iterable<String>.empty();
        return brands.where((b) => b.toLowerCase().contains(q)).take(8);
      },
      onSelected: onSelected,

      // ✅ Rounded dropdown menu
      optionsViewBuilder: (context, onOptionSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 6,
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 6),
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  return InkWell(
                    onTap: () => onOptionSelected(option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Text(option, style: const TextStyle(fontSize: 16)),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },

      fieldViewBuilder: (context, textCtrl, focusNode, onFieldSubmitted) {
        // Keep Autocomplete’s controller in sync with our external controller
        textCtrl.value = controller.value;
        textCtrl.addListener(() {
          controller.value = textCtrl.value;
        });

        return TextFormField(
          controller: textCtrl,
          focusNode: focusNode,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Brand',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            suffixIcon: enabled ? const Icon(Icons.arrow_drop_down) : const SizedBox.shrink(),
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
        );
      },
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

  const _Field({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
    );
  }
}