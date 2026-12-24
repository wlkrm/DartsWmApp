import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'common.dart';

/// Kurzer Turnierstand, z. B. "Ausgeschieden in der 2. Runde".
String playerStanding(Tournament t, String key) {
  if (t.isChampion(key)) return 'Weltmeister';
  final last = t.matchesOf(key).last;
  if (t.isOut(key)) return 'Ausgeschieden: ${last.round.label}';
  return 'Im Turnier: ${last.round.label}';
}

class PlayerPage extends StatelessWidget {
  const PlayerPage(this.playerKey, {super.key});
  final String playerKey;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = state.tournament!;
    final text = Theme.of(context).textTheme;
    final player = state.player(playerKey);
    final ranking = state.ranking(playerKey);
    final wiki = state.wikiUrl(playerKey);
    final past = t
        .matchesOf(playerKey)
        .where((m) => m.finished)
        .toList()
        .reversed;
    return Scaffold(
      appBar: AppBar(
        title: Text('${player.name} (${ranking?.rank ?? '–'})'),
        actions: [FollowButton(playerKey)],
      ),
      body: PageWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            Text(
              [?player.country, playerStanding(t, playerKey)].join(' · '),
              style: text.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              ranking == null
                  ? 'Kein Platz in der Order of Merit'
                  : 'Order of Merit: Platz ${ranking.rank} · '
                        '${_pounds(ranking.prizePounds)} Preisgeld',
            ),
            const SizedBox(height: 16),
            if (wiki != null)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => openUrl(context, wiki),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Wikipedia-Profil'),
                ),
              ),
            const SizedBox(height: 32),
            NextMatch(playerKey),
            const SizedBox(height: 32),
            Text('Turnierstatistik', style: text.titleMedium),
            const SizedBox(height: 16),
            StatsView(playerKey),
            const SizedBox(height: 32),
            if (past.isNotEmpty)
              Text('Bisherige Spiele', style: text.titleMedium),
            for (final m in past) MatchCard(m),
          ],
        ),
      ),
    );
  }
}

String _pounds(int pounds) {
  final digits = pounds.toString();
  return '£${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.')}';
}

class NextMatch extends StatelessWidget {
  const NextMatch(this.playerKey, {super.key});
  final String playerKey;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).tournament!;
    final next = t.nextMatch(playerKey);
    if (next == null) return Text(playerStanding(t, playerKey));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nächstes Spiel', style: Theme.of(context).textTheme.titleSmall),
        MatchCard(next),
      ],
    );
  }
}

class StatsView extends StatelessWidget {
  const StatsView(this.playerKey, {super.key});
  final String playerKey;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).tournament!.statsOf(playerKey);
    if (s.played == 0) return const Text('Noch kein Spiel beendet.');
    final mean = s.meanAverage, best = s.bestAverage;
    final text = Theme.of(context).textTheme;
    final values = [
      ('Siege', '${s.won} von ${s.played}'),
      ('Sätze', '${s.setsWon}:${s.setsLost}'),
      ('Legs', '${s.legsWon}:${s.legsLost}'),
      if (mean != null) ('Ø pro Spiel', formatNumber(mean)),
      if (best != null) ('Bester Average', formatNumber(best)),
    ];
    return Wrap(
      spacing: 32,
      runSpacing: 20,
      children: [
        for (final (label, value) in values)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: text.titleMedium),
              Text(label, style: text.bodySmall),
            ],
          ),
      ],
    );
  }
}
