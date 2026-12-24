import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'common.dart';
import 'player_page.dart';
import 'strings.dart';

enum _View {
  champions,
  years,
  nineDarters;

  String label(S s) => switch (this) {
    champions => s.champions,
    years => s.allYears,
    nineDarters => s.nineDarters,
  };
}

/// Frühere Weltmeisterschaften: Rekordsieger, alle Finals und Neun-Darter.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  var _view = _View.champions;

  @override
  Widget build(BuildContext context) {
    final history = AppScope.of(context).history;
    if (history == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final text = Theme.of(context).textTheme, s = S.of(context);
    final records = history.records;
    final champions = records.where((r) => r.titles.isNotEmpty);
    final others = records.where((r) => r.titles.isEmpty);

    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: Text(title, style: text.titleSmall),
    );

    return PageWidth(
      child: ListView(
        // Eigene Scrollposition je Ansicht.
        key: ValueKey(_view),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          SegmentedButton<_View>(
            showSelectedIcon: false,
            segments: [
              for (final v in _View.values)
                ButtonSegment(value: v, label: Text(v.label(s))),
            ],
            selected: {_view},
            onSelectionChanged: (v) => setState(() => _view = v.single),
          ),
          ...switch (_view) {
            _View.champions => [
              heading(s.championsSince(history.finals.last.year)),
              for (final r in champions) _RecordCard(r),
              heading(s.finalistsWithoutTitle),
              for (final r in others) _RecordCard(r),
            ],
            _View.years => [
              heading(s.championshipCount(history.finals.length)),
              for (final f in history.finals) _FinalCard(f),
            ],
            _View.nineDarters => [
              heading(s.nineDarterCount(history.nineDarters.length)),
              for (final n in history.nineDarters) _NineDarterCard(n),
            ],
          },
        ],
      ),
    );
  }
}

/// Name aus der Historie. Wer dieses Jahr dabei ist, führt zur Spielerseite.
class _Name extends StatelessWidget {
  const _Name(this.name, {this.bold = false});
  final String name;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final key = playerKey(name);
    final current = AppScope.of(context).tournament!.players.containsKey(key);
    final label = Text(
      name,
      style: Theme.of(context).textTheme.bodyLarge!.copyWith(
        fontWeight: bold ? FontWeight.w700 : null,
        color: current ? Theme.of(context).colorScheme.primary : null,
      ),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: current
          ? InkWell(
              onTap: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => PlayerPage(key))),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: label,
              ),
            )
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: label,
            ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: const EdgeInsets.symmetric(vertical: 8),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: child,
    ),
  );
}

class _RecordCard extends StatelessWidget {
  const _RecordCard(this.record);
  final FinalRecord record;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, s = S.of(context);
    final n = record.titles.length;
    return _HistoryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _Name(record.name, bold: n > 0)),
              if (n > 0) Text(s.titles(n), style: text.titleMedium),
            ],
          ),
          if (n > 0) Text(s.wonYears(record.titles)),
          if (record.lostFinals.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(s.lostFinals(record.lostFinals), style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _FinalCard extends StatelessWidget {
  const _FinalCard(this.result);
  final PastFinal result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, s = S.of(context);
    Widget side(String name, double? avg, int score, bool won) => Row(
      children: [
        Expanded(child: _Name(name, bold: won)),
        if (avg != null) Text(s.average(avg), style: text.bodySmall),
        SizedBox(
          width: 32,
          child: Text(
            '$score',
            textAlign: TextAlign.end,
            style: text.titleMedium!.copyWith(
              fontWeight: won ? FontWeight.w800 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
    return _HistoryCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.championship(result.year),
                  style: text.titleSmall,
                ),
              ),
              IconButton(
                tooltip: s.openChampionship(result.year),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.open_in_new, size: 16),
                onPressed: () => openUrl(
                  context,
                  Uri.https(
                    'en.wikipedia.org',
                    '/wiki/${result.article.replaceAll(' ', '_')}',
                  ),
                ),
              ),
            ],
          ),
          side(result.champion, result.championAverage, result.score.$1, true),
          side(result.runnerUp, result.runnerUpAverage, result.score.$2, false),
        ],
      ),
    );
  }
}

class _NineDarterCard extends StatelessWidget {
  const _NineDarterCard(this.nine);
  final NineDarter nine;

  @override
  Widget build(BuildContext context) => _HistoryCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${S.of(context).championship(nine.year)} · '
          '${S.of(context).pastRound(nine.round)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        _Name(nine.player, bold: true),
        Text(S.of(context).nineDarterResult(nine)),
      ],
    ),
  );
}
