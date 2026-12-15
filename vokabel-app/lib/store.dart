import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which side of a card is shown first / asked.
enum Direction { defToWord, wordToDef, mixed }

class Entry {
  final int unit;
  final String word;
  final String definition;
  final String example;

  Entry(this.unit, this.word, this.definition, this.example);

  factory Entry.fromJson(Map<String, dynamic> j) =>
      Entry(j['unit'] as int, j['word'] as String, j['definition'] as String,
          j['example'] as String);

  String get id => '$unit|$word';

  /// Word as shown to the learner: "(to) align" -> "to align".
  String get display => word
      .replaceAll('(to)', 'to')
      .replaceAllMapped(RegExp(r'^\(to (\w+)\)$'), (m) => 'to ${m[1]}')
      .replaceAll('(-)', '-')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Example sentence with the target word blanked out is not reliable for
  /// phrases, so the example is shown as-is.
  static String _norm(String s) {
    var t = s.toLowerCase();
    t = t.replaceAll('’', "'").replaceAll('(-)', '-');
    t = t.replaceAll(RegExp(r'\(to\)|\bto\b'), ' ');
    t = t.replaceAll(RegExp(r"[^a-z0-9 ]"), ' ');
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Lenient comparison for typed answers.
  bool matches(String input) {
    final a = _norm(input);
    if (a.isEmpty) return false;
    if (a == _norm(word)) return true;
    // Allow answers without parenthesised extras, e.g. "lofty" for "Lofty (goals)".
    final stripped = _norm(word.replaceAll(RegExp(r'\([^)]*\)'), ''));
    return stripped.isNotEmpty && a == stripped;
  }
}

/// Loads the vocabulary and stores simple Leitner-style learning progress
/// (box 0..3) per word on the device.
class Store {
  final List<Entry> all;
  final SharedPreferences _prefs;
  final Map<String, int> _box;
  static const maxBox = 3;

  Store._(this.all, this._prefs, this._box);

  static Future<Store> load() async {
    final raw = await rootBundle.loadString('assets/vocab.json');
    final all = (jsonDecode(raw) as List)
        .map((e) => Entry.fromJson(e as Map<String, dynamic>))
        .toList();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('progress');
    final box = <String, int>{};
    if (saved != null) {
      (jsonDecode(saved) as Map<String, dynamic>)
          .forEach((k, v) => box[k] = v as int);
    }
    return Store._(all, prefs, box);
  }

  List<int> get units => (all.map((e) => e.unit).toSet().toList()..sort());

  List<Entry> unit(int u) => all.where((e) => e.unit == u).toList();

  int box(Entry e) => _box[e.id] ?? 0;

  bool isKnown(Entry e) => box(e) >= maxBox;

  /// Words that are not mastered yet.
  List<Entry> hard(Iterable<Entry> from) =>
      from.where((e) => !isKnown(e)).toList();

  double mastery(Iterable<Entry> from) {
    final l = from.toList();
    if (l.isEmpty) return 0;
    return l.fold<int>(0, (s, e) => s + box(e)) / (l.length * maxBox);
  }

  void record(Entry e, bool correct) {
    _box[e.id] = correct ? min(maxBox, box(e) + 1) : 0;
    _prefs.setString('progress', jsonEncode(_box));
  }

  void reset() {
    _box.clear();
    _prefs.remove('progress');
  }
}
