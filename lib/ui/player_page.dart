import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'common.dart';
import 'strings.dart';

class PlayerPage extends StatelessWidget {
  const PlayerPage(this.playerKey, {super.key});
  final String playerKey;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = state.tournament!, s = S.of(context);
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
              [?player.country, s.standing(t, playerKey)].join(' · '),
              style: text.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(ranking == null ? s.unranked : s.ranked(ranking)),
            const SizedBox(height: 16),
            if (wiki != null)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => openUrl(context, wiki),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text(s.wikipediaProfile),
                ),
              ),
            const SizedBox(height: 32),
            NextMatch(playerKey),
            const SizedBox(height: 32),
            Text(s.statistics, style: text.titleMedium),
            const SizedBox(height: 16),
            StatsView(playerKey),
            const SizedBox(height: 32),
            if (past.isNotEmpty) Text(s.pastMatches, style: text.titleMedium),
            for (final m in past) MatchCard(m),
          ],
        ),
      ),
    );
  }
}

class NextMatch extends StatelessWidget {
  const NextMatch(this.playerKey, {super.key});
  final String playerKey;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).tournament!, s = S.of(context);
    final next = t.nextMatch(playerKey);
    if (next == null) return Text(s.standing(t, playerKey));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.nextMatch, style: Theme.of(context).textTheme.titleSmall),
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
    final strings = S.of(context);
    if (s.played == 0) return Text(strings.noFinishedMatch);
    final mean = s.meanAverage, best = s.bestAverage;
    final text = Theme.of(context).textTheme;
    final values = [
      (strings.wins, strings.wonOf(s.won, s.played)),
      (strings.sets, strings.score(s.setsWon, s.setsLost)),
      (strings.legs, strings.score(s.legsWon, s.legsLost)),
      if (mean != null) (strings.averagePerMatch, strings.number(mean)),
      if (best != null) (strings.bestAverage, strings.number(best)),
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
