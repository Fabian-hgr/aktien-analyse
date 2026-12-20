import 'dart:math';

import 'package:flutter/material.dart';

import 'flashcards.dart';
import 'quiz.dart';
import 'store.dart';
import 'wordlist.dart';

late Store store;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  store = await Store.load();
  runApp(const VocabApp());
}

class VocabApp extends StatelessWidget {
  const VocabApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'EPC1 Vokabeln',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            useMaterial3: true,
            brightness: Brightness.light),
        darkTheme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            useMaterial3: true,
            brightness: Brightness.dark),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Set<int> selected = store.units.toSet();
  Direction direction = Direction.defToWord;
  bool onlyHard = false;
  int testSize = 20;

  List<Entry> get pool {
    final l = store.all.where((e) => selected.contains(e.unit)).toList();
    return onlyHard ? store.hard(l) : l;
  }

  Future<void> open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    setState(() {}); // refresh progress
  }

  void start(String kind) {
    final p = pool;
    if (p.length < (kind == 'cards' ? 1 : 4)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(onlyHard
              ? 'Zu wenige schwierige Wörter in dieser Auswahl.'
              : 'Bitte mindestens eine Unit auswählen.')));
      return;
    }
    switch (kind) {
      case 'cards':
        open(FlashcardsPage(entries: p, direction: direction));
      case 'mc':
        open(QuizPage(entries: p, direction: direction, mode: QuizMode.practice));
      default:
        final l = [...p]..shuffle();
        open(QuizPage(
            entries: l.take(min(testSize, l.length)).toList(),
            direction: direction,
            mode: QuizMode.test));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = pool;
    return Scaffold(
      appBar: AppBar(
        title: const Text('EPC1 Vokabeln'),
        actions: [
          IconButton(
            tooltip: 'Fortschritt zurücksetzen',
            icon: const Icon(Icons.restart_alt),
            onPressed: () async {
              final ok = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                        title: const Text('Fortschritt zurücksetzen?'),
                        content: const Text('Alle Lernstände werden gelöscht.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(c, false),
                              child: const Text('Abbrechen')),
                          TextButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('Zurücksetzen')),
                        ],
                      ));
              if (ok == true) setState(store.reset);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Units', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final u in store.units)
            Card(
              child: CheckboxListTile(
                value: selected.contains(u),
                onChanged: (v) =>
                    setState(() => v! ? selected.add(u) : selected.remove(u)),
                title: Text('Unit $u'),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    Expanded(
                        child: LinearProgressIndicator(
                            value: store.mastery(store.unit(u)))),
                    const SizedBox(width: 12),
                    Text('${store.unit(u).where(store.isKnown).length}'
                        ' / ${store.unit(u).length}'),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text('Einstellungen', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<Direction>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: Direction.defToWord, label: Text('Erkl. → Wort')),
              ButtonSegment(value: Direction.wordToDef, label: Text('Wort → Erkl.')),
              ButtonSegment(value: Direction.mixed, label: Text('Gemischt')),
            ],
            selected: {direction},
            onSelectionChanged: (s) => setState(() => direction = s.first),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Nur noch nicht gelernte Wörter'),
            value: onlyHard,
            onChanged: (v) => setState(() => onlyHard = v),
          ),
          Row(children: [
            const Text('Fragen im Test:'),
            const SizedBox(width: 12),
            DropdownButton<int>(
              value: testSize,
              items: [10, 20, 30, 50, 104]
                  .map((n) => DropdownMenuItem(
                      value: n, child: Text(n == 104 ? 'Alle' : '$n')))
                  .toList(),
              onChanged: (v) => setState(() => testSize = v!),
            ),
          ]),
          const SizedBox(height: 8),
          Text('${p.length} Wörter ausgewählt',
              style: TextStyle(color: cs.outline)),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: () => open(WordListPage(units: {...selected})),
            icon: const Icon(Icons.list_alt),
            label: const Text('Wortliste (alle Wörter ansehen)'),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: () => start('cards'),
            icon: const Icon(Icons.style),
            label: const Text('Lernen (Karteikarten)'),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: () => start('mc'),
            icon: const Icon(Icons.checklist),
            label: const Text('Multiple Choice'),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: () => start('test'),
            icon: const Icon(Icons.quiz),
            label: const Text('Test (mit Note)'),
          ),
        ]),
      ),
    );
  }
}
