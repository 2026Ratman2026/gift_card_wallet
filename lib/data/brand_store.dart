import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../models/gift_card.dart';

class BrandProfile {
  final String logoUrl;
  final int? brandColorArgb; // stored as int (Color value)

  const BrandProfile({
    required this.logoUrl,
    this.brandColorArgb,
  });

  Map<String, dynamic> toJson() => {
        'logoUrl': logoUrl,
        'brandColorArgb': brandColorArgb,
      };

  static BrandProfile fromJson(Map<String, dynamic> json) {
    return BrandProfile(
      logoUrl: (json['logoUrl'] as String?) ?? '',
      brandColorArgb: json['brandColorArgb'] as int?,
    );
  }

  Color? get brandColor => brandColorArgb == null ? null : Color(brandColorArgb!);
}

class BrandStore {
  static const _brandsKey = 'brands_v1';

  static String _norm(String s) => s.trim();

  static Future<Map<String, BrandProfile>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_brandsKey);
    if (raw == null || raw.isEmpty) return {};

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) {
        return MapEntry(_norm(k), BrandProfile.fromJson((v as Map).cast<String, dynamic>()));
      });
    } catch (_) {
      return {};
    }
  }

  static Future<void> saveAll(Map<String, BrandProfile> brands) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      brands.map((k, v) => MapEntry(k, v.toJson())),
    );
    await prefs.setString(_brandsKey, encoded);
  }

  /// Option A behavior: overwrite to most recent.
  static Future<void> upsert({
    required String brandName,
    required String? logoUrl,
    required Color? brandColor,
  }) async {
    final name = _norm(brandName);
    final url = (logoUrl ?? '').trim();
    if (name.isEmpty || url.isEmpty) return;

    final brands = await loadAll();
    brands[name] = BrandProfile(
      logoUrl: url,
      brandColorArgb: brandColor?.toARGB32(),
    );
    await saveAll(brands);
  }

  static Future<void> upsertFromCard(GiftCard card) async {
    await upsert(
      brandName: card.brandName,
      logoUrl: card.logoUrl,
      brandColor: card.brandColor,
    );
  }
}