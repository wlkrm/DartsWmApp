import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/repository.dart';
import 'bracket_page.dart';
import 'common.dart';
import 'history_page.dart';
import 'matches_page.dart';
import 'players_pages.dart';
import 'strings.dart';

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
    // Do not keep loading in the background.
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
    final state = AppScope.of(context), s = S.of(context);
    return Scaffold(
      appBar: AppBar(
        // Shrink instead of truncating on narrow phones.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(s.appTitle)),
        actions: [
          PopupMenuButton<String>(
            tooltip: s.language,
            icon: const Icon(Icons.language),
            // An empty value, because null means "cancelled" in the menu.
            onSelected: (v) => state.setLanguage(v.isEmpty ? null : v),
            itemBuilder: (_) => [
              for (final (code, label) in [
                ('', s.deviceLanguage),
                ('de', 'Deutsch'),
                ('en', 'English'),
              ])
                CheckedPopupMenuItem(
                  value: code,
                  checked: (state.language ?? '') == code,
                  child: Text(label),
                ),
            ],
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: s.sources,
            icon: const Icon(Icons.info_outline),
            onPressed: () => _showSources(context),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: s.refresh,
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
                        EmptyHint(Icons.cloud_off, s.error(state.error!)),
                        FilledButton(
                          onPressed: state.refresh,
                          child: Text(s.retry),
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
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.account_tree_outlined),
            label: s.bracket,
          ),
          NavigationDestination(
            icon: Icon(Icons.scoreboard_outlined),
            label: s.matches,
          ),
          NavigationDestination(
            icon: Icon(Icons.star_border),
            selectedIcon: Icon(Icons.star),
            label: s.following,
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: s.players,
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: s.history,
          ),
        ],
      ),
    );
  }

  void _showSources(BuildContext context) {
    final s = S.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.sources),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(s.sourcesIntro),
              const SizedBox(height: 8),
              for (final (label, url) in [
                (s.sourceTournament, wikiPage(Repository.page)),
                (s.history, wikiPage(Repository.historyPage)),
                ('Order of Merit', wikiPage(Repository.rankingsPage)),
                (s.ccLicense, s.ccLicenseUrl),
              ])
                TextButton.icon(
                  onPressed: () => openUrl(context, url),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text(label),
                ),
              const SizedBox(height: 8),
              Text(s.sourcesNote),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: s.appTitle,
                  applicationLegalese: s.codeLicense,
                ),
                icon: const Icon(Icons.description_outlined, size: 16),
                label: Text(s.openSourceLicenses),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.close),
          ),
        ],
      ),
    );
  }
}

/// Shows how old the results and the ranking are.
class _Freshness extends StatelessWidget {
  const _Freshness();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final at = state.updatedAt, r = state.rankings, s = S.of(context);
    final parts = [
      if (state.error != null) s.error(state.error!),
      if (at != null) s.resultsAt(at, state.now),
      if (r != null) s.rankingAt(r.asOf),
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
