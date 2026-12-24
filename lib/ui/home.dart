import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/repository.dart';
import 'bracket_page.dart';
import 'common.dart';
import 'history_page.dart';
import 'matches_page.dart';
import 'players_pages.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _interval = Duration(minutes: 2);
  var _tab = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      _interval,
      (_) => context
          .getInheritedWidgetOfExactType<AppScope>()!
          .notifier!
          .refresh(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Im Hintergrund nicht weiter laden.
    if (state == AppLifecycleState.resumed) {
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!.refresh();
      _startTimer();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Darts WM 2026/27'),
        actions: [
          IconButton(
            tooltip: 'Datenquellen',
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showSources(context),
          ),
          IconButton(
            tooltip: 'Aktualisieren',
            onPressed: state.loading ? null : state.refresh,
            icon: state.loading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: state.tournament == null
          ? Center(
              child: state.loading || state.error == null
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EmptyHint(Icons.cloud_off, state.error!),
                        FilledButton(
                          onPressed: state.refresh,
                          child: const Text('Erneut versuchen'),
                        ),
                      ],
                    ),
            )
          : Column(
              children: [
                const _Freshness(),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: const [
                      BracketPage(),
                      MatchesPage(),
                      FollowedPage(),
                      PlayersPage(),
                      HistoryPage(),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_tree_outlined),
            label: 'Baum',
          ),
          NavigationDestination(
            icon: Icon(Icons.scoreboard_outlined),
            label: 'Spiele',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_border),
            selectedIcon: Icon(Icons.star),
            label: 'Gefolgt',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'Spieler',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Historie',
          ),
        ],
      ),
    );
  }

  void _showSources(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Datenquellen'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Alle Daten stammen von den Autorinnen und Autoren der '
              'englischen Wikipedia und stehen unter CC BY-SA 4.0. Die App '
              'liest sie aus, übersetzt sie teilweise und berechnet daraus '
              'Statistiken. Die so bearbeiteten Daten stehen unter derselben '
              'Lizenz.',
            ),
            const SizedBox(height: 8),
            for (final (label, url) in [
              ('Turnier und Ergebnisse', wikiPage(Repository.page)),
              ('Historie', wikiPage(Repository.historyPage)),
              ('Order of Merit', wikiPage(Repository.rankingsPage)),
              (
                'Lizenz CC BY-SA 4.0',
                Uri.https('creativecommons.org', '/licenses/by-sa/4.0/deed.de'),
              ),
            ])
              TextButton.icon(
                onPressed: () => openUrl(context, url),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(label),
              ),
            const SizedBox(height: 8),
            const Text(
              'Ergebnisse erscheinen, sobald sie in der Wikipedia eingetragen '
              'sind, meist kurz nach Spielende. Die Order of Merit enthält '
              'das Preisgeld dieser WM noch nicht. Wer dort nicht geführt '
              'wird, hat statt der Platzierung einen Strich.\n\n'
              'Die App ist kein Angebot der PDC oder der Wikimedia Foundation.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Schließen'),
        ),
      ],
    ),
  );
}

/// Zeigt, wie alt Ergebnisse und Rangliste sind.
class _Freshness extends StatelessWidget {
  const _Freshness();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final at = state.updatedAt, r = state.rankings;
    String stamp(DateTime t) => sameDay(t, state.now)
        ? '${formatTime(t)} Uhr'
        : '${formatDay(t)}, ${formatTime(t)} Uhr';
    final parts = [
      if (state.error != null) state.error!,
      if (at != null) 'Ergebnisse: ${stamp(at)}',
      if (r != null) '(Order of Merit): Stand ${formatDay(r.asOf)}',
    ];
    return Container(
      width: double.infinity,
      color: state.error == null ? null : colors.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        parts.join(' · '),
        style: Theme.of(context).textTheme.bodySmall!.copyWith(
          color: state.error == null
              ? colors.onSurfaceVariant
              : colors.onErrorContainer,
        ),
      ),
    );
  }
}
