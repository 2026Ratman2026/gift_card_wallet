import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/gift_card.dart';

class BrandProfile {
  final String displayName; // what the user sees
  final String logoUrl;
  final int? brandColorArgb; // stored as int (ARGB)

  const BrandProfile({
    required this.displayName,
    required this.logoUrl,
    this.brandColorArgb,
  });

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'logoUrl': logoUrl,
        'brandColorArgb': brandColorArgb,
      };

  static BrandProfile fromJson(Map<String, dynamic> json, {required String fallbackDisplayName}) {
    return BrandProfile(
      displayName: (json['displayName'] as String?)?.trim().isNotEmpty == true
          ? (json['displayName'] as String).trim()
          : fallbackDisplayName,
      logoUrl: (json['logoUrl'] as String?) ?? '',
      brandColorArgb: json['brandColorArgb'] as int?,
    );
  }

  Color? get brandColor => brandColorArgb == null ? null : Color(brandColorArgb!);
}

class BrandStore {
  static const _brandsKey = 'brands_v2';

  /// Canonical key used for identity (never shown to user)
  static String _key(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

    static String _normalizeDisplayName(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return trimmed;

    // If user typed all lowercase, title-case it
    final isAllLower = trimmed == trimmed.toLowerCase();
    if (!isAllLower) return trimmed;

    return trimmed
        .split(' ')
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  static Future<Map<String, BrandProfile>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();

    // Migration: support older key if present
    final rawV2 = prefs.getString(_brandsKey);
    if (rawV2 != null && rawV2.isNotEmpty) {
      return _decode(rawV2);
    }

    final rawV1 = prefs.getString('brands_v1');
    if (rawV1 != null && rawV1.isNotEmpty) {
      final decoded = _decode(rawV1);

      // Save migrated copy into v2 (non-destructive, future-proof)
      await saveAll(decoded);

      // (Optional) keep v1 around; we won't delete it to be safe
      return decoded;
    }

    return {};
  }

  static Map<String, BrandProfile> _decode(String raw) {
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, BrandProfile>{};

      decoded.forEach((storedKey, value) {
        final map = (value as Map).cast<String, dynamic>();

        // Backwards compatible:
        // - v1 had no displayName (storedKey was usually "Amazon")
        // - v2 has displayName
        final displayName = (map['displayName'] as String?) ?? storedKey;
        final k = _key(displayName);

        result[k] = BrandProfile.fromJson(
          map,
          fallbackDisplayName: displayName.trim(),
        );
      });

      return result;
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
    final displayName = _normalizeDisplayName(brandName);
    if (displayName.isEmpty) return;

    final key = _key(displayName);
    final url = (logoUrl ?? '').trim();
    if (url.isEmpty) return; // we only store a brand once we have a logo url

    final brands = await loadAll();

    brands[key] = BrandProfile(
      displayName: displayName,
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

  /// Helper: given what user selected, find the stored profile (case-insensitive, space-normalized)
  static BrandProfile? findByDisplayName(Map<String, BrandProfile> brands, String displayName) {
    final key = _key(displayName);
    return brands[key];
  }
}