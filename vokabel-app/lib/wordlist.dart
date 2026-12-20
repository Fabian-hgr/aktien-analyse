import 'package:flutter/material.dart';

import 'main.dart' show store;
import 'store.dart';

/// Shows all words on one list so they can be read through before learning.
class WordListPage extends StatefulWidget {
  /// Units pre-selected as filter (null = all).
  final Set<int>? units;
  const WordListPage({super.key, this.units});

  @override
  State<WordListPage> createState() => _WordListPageState();
}

class _WordListPageState extends State<WordListPage> {
  late Set<int> units = {...(widget.units ?? store.units)};
  String query = '';
  bool expandAll = false;
  bool showDefinitions = true;
  int gen = 0; // forces tiles to rebuild when expandAll changes

  List<Entry> get entries {
    final q = query.trim().toLowerCase();
    return store.all
        .where((e) => units.contains(e.unit))
        .where((e) =>
            q.isEmpty ||
            e.display.toLowerCase().contains(q) ||
            e.definition.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) {
        final c = a.unit.compareTo(b.unit);
        return c != 0
            ? c
            : a.display
                .replaceFirst(RegExp(r'^to '), '')
                .toLowerCase()
                .compareTo(
                    b.display.replaceFirst(RegExp(r'^to '), '').toLowerCase());
      });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = entries;
    final children = <Widget>[];
    int? lastUnit;
    for (final e in list) {
      if (e.unit != lastUnit) {
        lastUnit = e.unit;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('Unit ${e.unit}',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: cs.primary)),
        ));
      }
      children.add(ExpansionTile(
        key: ValueKey('$gen-${e.id}'),
        initiallyExpanded: expandAll,
        title: Text(e.display,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        subtitle: showDefinitions
            ? Text(e.definition, maxLines: 2, overflow: TextOverflow.ellipsis)
            : null,
        trailing: Icon(
            store.isKnown(e)
                ? Icons.check_circle
                : store.box(e) > 0
                    ? Icons.timelapse
                    : Icons.circle_outlined,
            color: store.isKnown(e) ? Colors.green : cs.outline),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(e.definition, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          Text(e.example,
              style: TextStyle(
                  fontStyle: FontStyle.italic, color: cs.onSurfaceVariant)),
        ],
      ));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Wortliste (${list.length})'),
        actions: [
          IconButton(
            tooltip: showDefinitions ? 'Erklärungen ausblenden' : 'Erklärungen einblenden',
            icon: Icon(showDefinitions ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => showDefinitions = !showDefinitions),
          ),
          IconButton(
            tooltip: expandAll ? 'Alle zuklappen' : 'Alle aufklappen',
            icon: Icon(expandAll ? Icons.unfold_less : Icons.unfold_more),
            onPressed: () => setState(() {
              expandAll = !expandAll;
              gen++;
            }),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Suchen…',
                border: OutlineInputBorder()),
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final u in store.units)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  child: FilterChip(
                    label: Text('Unit $u'),
                    selected: units.contains(u),
                    onSelected: (v) =>
                        setState(() => v ? units.add(u) : units.remove(u)),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('Keine Wörter gefunden.'))
              : ListView(children: children),
        ),
      ]),
    );
  }
}
