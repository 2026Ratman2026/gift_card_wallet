import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/gift_card.dart';

class LocalStore {
  static const _cardsKey = 'cards_v1';

  static Future<List<GiftCard>> loadCards() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cardsKey);

    if (raw == null) {
      // ignore: avoid_print
      print('[LocalStore] loadCards: no saved data found');
      return [];
    }

    try {
      final decoded = jsonDecode(raw) as List;
      final cards = decoded
          .map((e) => GiftCard.fromJson(e as Map<String, dynamic>))
          .toList();

      // ignore: avoid_print
      print('[LocalStore] loadCards: loaded ${cards.length} card(s)');
      return cards;
    } catch (e) {
      // ignore: avoid_print
      print('[LocalStore] loadCards: FAILED to decode ($e)');
      return [];
    }
  }

  static Future<void> saveCards(List<GiftCard> cards) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(cards.map((c) => c.toJson()).toList());
    await prefs.setString(_cardsKey, encoded);

    // ignore: avoid_print
    print('[LocalStore] saveCards: saved ${cards.length} card(s)');
  }

  static Future<void> clearCards() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cardsKey);
    // ignore: avoid_print
    print('[LocalStore] clearCards: removed saved cards');
  }
}