import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'common.dart';
import 'matches_page.dart';
import 'player_page.dart';

/// Alle Teilnehmer mit Suche.
class PlayersPage extends StatefulWidget {
  const PlayersPage({super.key});

  @override
  State<PlayersPage> createState() => _PlayersPageState();
}

class _PlayersPageState extends State<PlayersPage> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = state.tournament!;
    final players = searchPlayers(state, _query);
    return PageWidth(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Name suchen',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: players.length,
              itemBuilder: (context, i) {
                final p = players[i];
                return ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  title: PlayerLabel(p.key),
                  subtitle: Text(
                    [?p.country, playerStanding(t, p.key)].join(' · '),
                  ),
                  trailing: FollowButton(p.key),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => PlayerPage(p.key)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Gefolgte Spieler: nächste Partie, Gegner und Statistik.
class FollowedPage extends StatelessWidget {
  const FollowedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = state.tournament!;
    final keys = [
      for (final p in searchPlayers(state, ''))
        if (state.followed.contains(p.key)) p.key,
    ];
    // Wer noch im Turnier ist, steht oben.
    final sorted = [...keys.where((k) => !t.isOut(k)), ...keys.where(t.isOut)];
    if (sorted.isEmpty) {
      return const Center(
        child: EmptyHint(
          Icons.star_border,
          'Du folgst noch niemandem.\nTippe unter „Spieler“ auf den Stern.',
        ),
      );
    }
    return PageWidth(
      child: RefreshIndicator(
        onRefresh: state.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            for (final k in sorted)
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: PlayerLabel(
                              k,
                              bold: true,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ),
                        FollowButton(k),
                      ],
                    ),
                    NextMatch(k),
                    const SizedBox(height: 16),
                    StatsView(k),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
