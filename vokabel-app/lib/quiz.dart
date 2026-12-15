import 'dart:math';

import 'package:flutter/material.dart';

import 'main.dart' show store;
import 'store.dart';

enum QuizMode { practice, test }

class _Question {
  final Entry entry;
  final bool askWord; // true: the word is asked for (given: definition)
  final bool write; // typed answer instead of multiple choice
  final List<String> options; // for multiple choice
  _Question(this.entry, this.askWord, this.write, this.options);

  String get prompt => askWord ? entry.definition : entry.display;
  String get correct => askWord ? entry.display : entry.definition;
}

class QuizPage extends StatefulWidget {
  final List<Entry> entries;
  final Direction direction;
  final QuizMode mode;
  const QuizPage(
      {super.key,
      required this.entries,
      required this.direction,
      required this.mode});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late final List<_Question> questions;
  final results = <bool>[];
  final given = <String>[];
  int i = 0;
  String? picked; // practice feedback state
  bool? lastCorrect;
  final controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    final r = Random();
    final list = [...widget.entries]..shuffle(r);
    questions = [
      for (var n = 0; n < list.length; n++) _build(list[n], n, r),
    ];
  }

  _Question _build(Entry e, int n, Random r) {
    final askWord = switch (widget.direction) {
      Direction.defToWord => true,
      Direction.wordToDef => false,
      Direction.mixed => r.nextBool(),
    };
    // Tests mix in typed answers (every third question, word asked only).
    final write = widget.mode == QuizMode.test && n % 3 == 2;
    final ask = write ? true : askWord;
    String text(Entry x) => ask ? x.display : x.definition;
    final pool = store.all.where((x) => x.id != e.id && text(x) != text(e)).toList()
      ..shuffle(r);
    final options = <String>{text(e)};
    for (final x in pool) {
      if (options.length == 4) break;
      options.add(text(x));
    }
    return _Question(e, ask, write, options.toList()..shuffle(r));
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void submit(String answer) {
    final q = questions[i];
    final ok = q.write ? q.entry.matches(answer) : answer == q.correct;
    store.record(q.entry, ok);
    results.add(ok);
    given.add(answer);
    if (widget.mode == QuizMode.practice) {
      setState(() {
        picked = answer;
        lastCorrect = ok;
      });
    } else {
      next();
    }
  }

  void next() {
    setState(() {
      i++;
      picked = null;
      lastCorrect = null;
      controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (i >= questions.length) return _result(context);
    final q = questions[i];
    final cs = Theme.of(context).colorScheme;
    final answered = picked != null;
    final title = widget.mode == QuizMode.test ? 'Test' : 'Multiple Choice';

    return Scaffold(
      appBar: AppBar(title: Text('$title ${i + 1} / ${questions.length}')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(children: [
            LinearProgressIndicator(value: i / questions.length),
            const SizedBox(height: 20),
            Text(
                q.write
                    ? 'Schreibe das englische Wort:'
                    : q.askWord
                        ? 'Welches Wort passt zur Erklärung?'
                        : 'Was bedeutet das Wort?',
                style: TextStyle(color: cs.outline)),
            const SizedBox(height: 8),
            Card(
              color: cs.surfaceContainerHigh,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(q.prompt,
                    style: TextStyle(
                        fontSize: q.askWord ? 20 : 28,
                        fontWeight: q.askWord ? FontWeight.normal : FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 16),
            if (q.write) ...[
              TextField(
                controller: controller,
                enabled: !answered,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                    border: OutlineInputBorder(), labelText: 'Deine Antwort'),
                onSubmitted: (v) => submit(v),
              ),
              const SizedBox(height: 12),
              if (!answered)
                FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                    onPressed: () => submit(controller.text),
                    child: const Text('Prüfen')),
            ] else
              for (final o in q.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.all(16),
                      backgroundColor: !answered
                          ? null
                          : o == q.correct
                              ? Colors.green.withValues(alpha: 0.25)
                              : o == picked
                                  ? cs.errorContainer
                                  : null,
                    ),
                    onPressed: answered ? null : () => submit(o),
                    child: Text(o,
                        style: TextStyle(
                            fontSize: 16, color: cs.onSurface)),
                  ),
                ),
            if (answered) ...[
              const SizedBox(height: 8),
              Text(lastCorrect! ? 'Richtig!' : 'Leider falsch.',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: lastCorrect! ? Colors.green : cs.error)),
              if (!lastCorrect!) Text('Richtig: ${q.correct}'),
              const SizedBox(height: 8),
              Text(q.entry.example,
                  style: TextStyle(
                      fontStyle: FontStyle.italic, color: cs.onSurfaceVariant)),
              const SizedBox(height: 16),
              FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: next,
                  child: Text(i + 1 == questions.length ? 'Ergebnis' : 'Weiter')),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _result(BuildContext context) {
    final total = questions.length;
    final right = results.where((r) => r).length;
    final grade = (1 + 5 * right / total);
    final wrong = [
      for (var n = 0; n < total; n++)
        if (!results[n]) n
    ];
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ergebnis')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Center(
              child: Text('$right / $total richtig',
                  style: Theme.of(context).textTheme.headlineMedium)),
          if (widget.mode == QuizMode.test)
            Center(
                child: Text('Note ${grade.toStringAsFixed(1)}',
                    style: Theme.of(context).textTheme.titleLarge)),
          const SizedBox(height: 16),
          if (wrong.isNotEmpty) ...[
            Text('Fehler', style: Theme.of(context).textTheme.titleMedium),
            for (final n in wrong)
              Card(
                child: ListTile(
                  title: Text(questions[n].entry.display),
                  subtitle: Text(
                      '${questions[n].entry.definition}\nDeine Antwort: ${given[n].isEmpty ? '–' : given[n]}'),
                  isThreeLine: true,
                  leading: Icon(Icons.close, color: cs.error),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => QuizPage(
                          entries: [for (final n in wrong) questions[n].entry],
                          direction: widget.direction,
                          mode: widget.mode))),
              icon: const Icon(Icons.replay),
              label: Text('${wrong.length} Fehler wiederholen'),
            ),
          ] else
            const Center(child: Text('Alles richtig – super!')),
          const SizedBox(height: 8),
          OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Zurück zur Übersicht')),
        ]),
      ),
    );
  }
}
