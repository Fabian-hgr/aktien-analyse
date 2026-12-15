import 'dart:math';

import 'package:flutter/material.dart';

import 'main.dart' show store;
import 'store.dart';

class FlashcardsPage extends StatefulWidget {
  final List<Entry> entries;
  final Direction direction;
  const FlashcardsPage(
      {super.key, required this.entries, required this.direction});

  @override
  State<FlashcardsPage> createState() => _FlashcardsPageState();
}

class _FlashcardsPageState extends State<FlashcardsPage> {
  late final List<Entry> queue;
  late final List<bool> wordFirst;
  int i = 0;
  bool flipped = false;
  final unknown = <Entry>[];

  @override
  void initState() {
    super.initState();
    queue = [...widget.entries]..shuffle();
    final r = Random();
    wordFirst = [
      for (var _ in queue)
        switch (widget.direction) {
          Direction.wordToDef => true,
          Direction.defToWord => false,
          Direction.mixed => r.nextBool(),
        }
    ];
  }

  void answer(bool known) {
    final e = queue[i];
    store.record(e, known);
    if (!known) unknown.add(e);
    setState(() {
      i++;
      flipped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (i >= queue.length) return _summary(context);
    final e = queue[i];
    final front = wordFirst[i];
    final cs = Theme.of(context).colorScheme;

    Widget side(bool isFront) {
      final showWord = isFront ? front : !front;
      return Column(
        key: ValueKey('$i-$isFront'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(isFront ? (front ? 'Wort' : 'Erklärung') : (front ? 'Erklärung' : 'Wort'),
              style: TextStyle(color: cs.outline, letterSpacing: 1)),
          const SizedBox(height: 16),
          Text(showWord ? e.display : e.definition,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: showWord ? 32 : 22,
                  fontWeight: showWord ? FontWeight.bold : FontWeight.normal)),
          if (!isFront) ...[
            const SizedBox(height: 24),
            Text(e.example,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontStyle: FontStyle.italic, color: cs.onSurfaceVariant)),
          ],
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Karteikarten ${i + 1} / ${queue.length}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            LinearProgressIndicator(value: i / queue.length),
            const SizedBox(height: 16),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => flipped = !flipped),
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (v > 300) answer(true);
                  if (v < -300) answer(false);
                },
                child: Card(
                  elevation: 3,
                  color: flipped ? cs.secondaryContainer : cs.surfaceContainerHigh,
                  child: SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                              minHeight: MediaQuery.of(context).size.height * 0.4),
                          child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: side(!flipped)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(flipped ? 'Gewusst? (Wischen: rechts = ja, links = nein)' : 'Tippen zum Umdrehen',
                style: TextStyle(color: cs.outline)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: cs.errorContainer),
                  onPressed: () => answer(false),
                  icon: const Icon(Icons.close),
                  label: const Text('Nicht gewusst'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: () => answer(true),
                  icon: const Icon(Icons.check),
                  label: const Text('Gewusst'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    final known = queue.length - unknown.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Fertig!')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.emoji_events, size: 72),
            const SizedBox(height: 16),
            Text('$known von ${queue.length} gewusst',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 24),
            if (unknown.isNotEmpty)
              FilledButton.icon(
                onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => FlashcardsPage(
                            entries: unknown, direction: widget.direction))),
                icon: const Icon(Icons.replay),
                label: Text('${unknown.length} unbekannte wiederholen'),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Zurück zur Übersicht')),
          ]),
        ),
      ),
    );
  }
}
