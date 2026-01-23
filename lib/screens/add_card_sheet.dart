import 'package:flutter/material.dart';
import '../models/gift_card.dart';

class AddCardSheet extends StatefulWidget {
  const AddCardSheet({super.key});

  @override
  State<AddCardSheet> createState() => _AddCardSheetState();
}

class _AddCardSheetState extends State<AddCardSheet> {
  final _formKey = GlobalKey<FormState>();

  final _brandCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _logoUrlCtrl = TextEditingController();

  @override
  void dispose() {
    _brandCtrl.dispose();
    _numberCtrl.dispose();
    _balanceCtrl.dispose();
    _logoUrlCtrl.dispose();
    super.dispose();
  }

  Color _colorFromBrand(String brand) {
    final cleaned = brand.trim();
    if (cleaned.isEmpty) return Colors.blueGrey;
    // Deterministic “nice” colour from name
    final hash = cleaned.codeUnits.fold<int>(0, (a, b) => (a + b) % 9973);
    return Colors.primaries[hash % Colors.primaries.length].shade600;
  }

  String _normalizeCardNumber(String raw) {
    // keep digits only, then group into 4s for readability (optional)
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i != 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final brand = _brandCtrl.text.trim();
    final number = _normalizeCardNumber(_numberCtrl.text);
    final balance = double.parse(_balanceCtrl.text.trim());
    final logoUrl = _logoUrlCtrl.text.trim();
    final color = _colorFromBrand(brand);

    final card = GiftCard(
      brandName: brand,
      cardNumber: number,
      balance: balance,
      logoUrl: logoUrl.isEmpty ? null : logoUrl,
      brandColor: color,
    );

    Navigator.of(context).pop(card);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Add gift card',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _brandCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Brand name',
                        hintText: 'e.g. Amazon',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter a brand name';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _numberCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Card number',
                        hintText: 'Digits only (we’ll format)',
                      ),
                      validator: (v) {
                        final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                        if (digits.length < 4) return 'Enter at least 4 digits';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _balanceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Balance (£)',
                        hintText: 'e.g. 25.00',
                      ),
                      validator: (v) {
                        final raw = (v ?? '').trim();
                        final parsed = double.tryParse(raw);
                        if (parsed == null) return 'Enter a valid number';
                        if (parsed < 0) return 'Balance can’t be negative';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _logoUrlCtrl,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Logo URL (optional)',
                        hintText: 'https://...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: const Text('Add card'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}