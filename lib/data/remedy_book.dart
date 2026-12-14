// remedy_book.dart — data layer over remedies.json (mirrors the Python `RemedyBook`).
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../config.dart';

class RemedyBook {
  final Map<String, dynamic> _data;
  RemedyBook._(this._data);

  /// Load the bundled remedies.json once.
  static Future<RemedyBook> load() async {
    final raw = await rootBundle.loadString(Config.remediesAsset);
    return RemedyBook._(json.decode(raw) as Map<String, dynamic>);
  }

  Map<String, dynamic> get meta =>
      (_data['meta'] as Map?)?.cast<String, dynamic>() ?? {};

  String disclaimer() => (meta['disclaimer'] as String?) ?? '';

  List<String> get languages =>
      ((meta['languages'] as List?)?.cast<String>()) ?? ['en'];

  /// UI chrome strings for a language, falling back to English.
  Map<String, dynamic> ui(String lang) {
    final block = (_data['ui'] as Map?)?.cast<String, dynamic>() ?? {};
    final m = (block[lang] ?? block['en']) as Map?;
    return m?.cast<String, dynamic>() ?? {};
  }

  String uiText(String lang, String key) => (ui(lang)[key] as String?) ?? '';

  Map<String, dynamic> disease(String label) {
    final d = (_data['diseases'] as Map?)?.cast<String, dynamic>() ?? {};
    return (d[label] as Map?)?.cast<String, dynamic>() ?? {};
  }

  /// Localized disease card for a language, or null (-> caller shows English).
  Map<String, dynamic>? localized(String label, String lang) {
    final loc = (disease(label)['localized'] as Map?)?.cast<String, dynamic>();
    final m = loc?[lang] as Map?;
    return m?.cast<String, dynamic>();
  }

  static String englishPretty(String label) =>
      label.replaceAll('___', ' – ').replaceAll('_', ' ');

  /// Human-readable name in the chosen language (localized name, else English).
  String prettyName(String label, String lang) {
    if (lang != 'en') {
      final loc = localized(label, lang);
      final name = loc?['name'] as String?;
      if (name != null && name.isNotEmpty) return name;
    }
    return englishPretty(label);
  }
}
