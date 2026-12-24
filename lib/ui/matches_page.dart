import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'common.dart';
import 'strings.dart';

enum MatchPhase {
  current,
  past,
  upcoming;

  String label(S s) => switch (this) {
    current => s.current,
    past => s.finished,
    upcoming => s.upcoming,
  };
}

/// Filter für die Spieleliste. Alle Bedingungen gelten gemeinsam.
class MatchFilter {
  const MatchFilter({
    this.players = const {},
    this.onlyFollowed = false,
    this.round,
    this.country,
  });

  final Set<String> players;
  final bool onlyFollowed;
  final Round? round;
  final String? country;

  List<DartsMatch> apply(
    Tournament t,
    MatchPhase phase,
    Set<String> followed,
    DateTime now,
  ) {
    bool any(DartsMatch m, bool Function(String) test) =>
        m.players.nonNulls.any(test);
    bool matchesPhase(DartsMatch m) {
      final today = m.sessionStart != null && sameDay(m.sessionStart!, now);
      return switch (phase) {
        // Heute (auch schon beendet) sowie alles, was gerade läuft.
        MatchPhase.current =>
          today ||
              !{
                MatchStatus.finished,
                MatchStatus.upcoming,
              }.contains(m.status(now)),
        MatchPhase.past => m.finished,
        MatchPhase.upcoming => m.status(now) == MatchStatus.upcoming,
      };
    }

    final result = [
      for (final m in t.matches)
        if (any(m, (_) => true) &&
            matchesPhase(m) &&
            (round == null || m.round == round) &&
            (players.isEmpty || any(m, players.contains)) &&
            (!onlyFollowed || any(m, followed.contains)) &&
            (country == null ||
                any(m, (k) => t.players[k]!.country == country)))
          m,
    ];
    int order(DartsMatch a, DartsMatch b) {
      final x = a.sessionStart, y = b.sessionStart;
      if (x == null || y == null) {
        if (x == null && y == null) {
          final r = a.round.index.compareTo(b.round.index);
          return r != 0 ? r : a.index.compareTo(b.index);
        }
        return x == null ? 1 : -1;
      }
      final c = x.compareTo(y);
      return c != 0 ? c : (a.number ?? 0).compareTo(b.number ?? 0);
    }

    result.sort(switch (phase) {
      MatchPhase.past => (a, b) => order(b, a),
      MatchPhase.upcoming => order,
      // Laufende und offene Partien vor den heutigen Ergebnissen.
      MatchPhase.current => (
        a,
        b,
      ) => a.finished == b.finished ? order(a, b) : (a.finished ? 1 : -1),
    });
    return result;
  }
}

class MatchesPage extends StatefulWidget {
  const MatchesPage({super.key});

  @override
  State<MatchesPage> createState() => _MatchesPageState();
}

class _MatchesPageState extends State<MatchesPage> {
  MatchPhase? _phase;
  final _players = <String>{};
  var _onlyFollowed = false;
  Round? _round;
  String? _country;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final t = state.tournament!, s = S.of(context);
    List<DartsMatch> list(MatchPhase p, MatchFilter f) =>
        f.apply(t, p, state.followed, state.now);
    // An spielfreien Tagen mit den nächsten Partien beginnen.
    final phase =
        _phase ??
        (list(MatchPhase.current, const MatchFilter()).isNotEmpty
            ? MatchPhase.current
            : list(MatchPhase.upcoming, const MatchFilter()).isNotEmpty
            ? MatchPhase.upcoming
            : MatchPhase.past);
    final matches = list(
      phase,
      MatchFilter(
        players: _players,
        onlyFollowed: _onlyFollowed,
        round: _round,
        country: _country,
      ),
    );
    final countries =
        t.players.values.map((p) => p.country).nonNulls.toSet().toList()
          ..sort();
    final filtered =
        _players.isNotEmpty ||
        _onlyFollowed ||
        _round != null ||
        _country != null;

    String group(DartsMatch m) => m.sessionStart == null
        ? '${s.round(m.round)} · ${s.matchWhen(t, m)}'
        : s.matchWhen(t, m);

    return PageWidth(
      child: RefreshIndicator(
        onRefresh: state.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<MatchPhase>(
                      showSelectedIcon: false,
                      segments: [
                        for (final p in MatchPhase.values)
                          ButtonSegment(value: p, label: Text(p.label(s))),
                      ],
                      selected: {phase},
                      onSelectionChanged: (v) =>
                          setState(() => _phase = v.single),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final k in _players)
                          InputChip(
                            label: Text(t.players[k]?.name ?? k),
                            onDeleted: () => setState(() => _players.remove(k)),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.person_search, size: 18),
                          label: Text(s.involving),
                          onPressed: _pickPlayer,
                        ),
                        FilterChip(
                          label: Text(s.onlyFollowed),
                          selected: _onlyFollowed,
                          onSelected: (v) => setState(() => _onlyFollowed = v),
                        ),
                        _menu<Round>(
                          s.allRounds,
                          _round,
                          Round.values,
                          s.round,
                          (r) => _round = r,
                        ),
                        _menu<String>(
                          s.allNations,
                          _country,
                          countries,
                          (c) => c,
                          (c) => _country = c,
                        ),
                        if (filtered)
                          TextButton(
                            onPressed: () => setState(() {
                              _players.clear();
                              _onlyFollowed = false;
                              _round = null;
                              _country = null;
                            }),
                            child: Text(s.clearFilters),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (matches.isEmpty)
              SliverToBoxAdapter(
                child: EmptyHint(
                  Icons.filter_alt_off,
                  filtered
                      ? s.noFilteredMatches(phase.label(s))
                      : s.noMatches(phase.label(s)),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList.builder(
                itemCount: matches.length,
                itemBuilder: (context, i) {
                  final m = matches[i];
                  final title = group(m);
                  final first = i == 0 || group(matches[i - 1]) != title;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (first)
                        Padding(
                          padding: const EdgeInsets.only(top: 28, bottom: 8),
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      MatchCard(m, showWhen: false),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menu<T extends Object>(
    String all,
    T? value,
    List<T> options,
    String Function(T) label,
    void Function(T?) set,
  ) => DropdownButton<T?>(
    value: value,
    underline: const SizedBox.shrink(),
    items: [
      DropdownMenuItem<T?>(value: null, child: Text(all)),
      for (final o in options)
        DropdownMenuItem<T?>(value: o, child: Text(label(o))),
    ],
    onChanged: (v) => setState(() => set(v)),
  );

  Future<void> _pickPlayer() async {
    final key = await showDialog<String>(
      context: context,
      builder: (_) => const _PlayerPicker(),
    );
    if (key != null && mounted) setState(() => _players.add(key));
  }
}

class _PlayerPicker extends StatefulWidget {
  const _PlayerPicker();

  @override
  State<_PlayerPicker> createState() => _PlayerPickerState();
}

class _PlayerPickerState extends State<_PlayerPicker> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final players = searchPlayers(AppScope.of(context), _query);
    final s = S.of(context);
    return AlertDialog(
      title: Text(s.matchesWith),
      content: SizedBox(
        width: 420,
        height: 460,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: s.searchName,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            Expanded(
              child: Material(
                type: MaterialType.transparency,
                child: ListView(
                  children: [
                    for (final p in players)
                      ListTile(
                        title: PlayerLabel(p.key, tappable: false),
                        onTap: () => Navigator.pop(context, p.key),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Spieler nach Order of Merit sortiert, gefiltert nach Name.
List<Player> searchPlayers(AppState state, String query) {
  final q = playerKey(query);
  int rank(Player p) => state.ranking(p.key)?.rank ?? 9999;
  return state.tournament!.players.values
      .where((p) => p.key.contains(q))
      .toList()
    ..sort((a, b) {
      final c = rank(a).compareTo(rank(b));
      return c != 0 ? c : a.name.compareTo(b.name);
    });
}
