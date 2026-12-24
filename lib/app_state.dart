import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data/models.dart';
import 'data/repository.dart';

/// Warum das Turnier nicht geladen werden konnte.
enum LoadError { connection, format }

class AppState extends ChangeNotifier {
  AppState(this._repo, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      followed = _repo.followed;

  final Repository _repo;
  final DateTime Function() _clock;
  final Set<String> followed;

  Tournament? tournament;
  RankingTable? rankings;
  History? history;
  DateTime? updatedAt;
  LoadError? error;
  bool loading = false;
  DateTime? _rankingsLoaded, _historyLoaded;

  DateTime get now => _clock();

  Future<void> start() async {
    final cached = _repo.cachedTournament();
    if (cached != null) {
      tournament = cached.$1;
      updatedAt = cached.$2;
    }
    rankings = await _repo.fallbackRankings();
    history = await _repo.fallbackHistory();
    notifyListeners();
    await refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    notifyListeners();
    // Nacheinander, wie es die API-Etikette von Wikimedia empfiehlt.
    await _loadTournament();
    notifyListeners();
    await _loadRankings();
    await _loadHistory();
    loading = false;
    notifyListeners();
  }

  Future<void> _loadTournament() async {
    try {
      tournament = await _repo.fetchTournament();
      updatedAt = now;
      error = null;
    } on FormatException {
      error = LoadError.format;
    } catch (_) {
      error = LoadError.connection;
    }
  }

  Future<void> _loadRankings() async {
    // Wikipedia pflegt die Rangliste höchstens alle paar Tage.
    final last = _rankingsLoaded;
    if (last != null && now.difference(last) < const Duration(hours: 12)) {
      return;
    }
    try {
      rankings = await _repo.fetchRankings();
      _rankingsLoaded = now;
    } catch (_) {
      // Der bisherige Stand bleibt sichtbar, die Kopfzeile nennt sein Datum.
    }
  }

  Future<void> _loadHistory() async {
    // Ändert sich nur einmal im Jahr.
    final last = _historyLoaded;
    if (last != null && now.difference(last) < const Duration(hours: 12)) {
      return;
    }
    try {
      history = await _repo.fetchHistory();
      _historyLoaded = now;
    } catch (_) {
      // Der bisherige Stand bleibt sichtbar.
    }
  }

  void toggleFollow(String key) {
    if (!followed.remove(key)) followed.add(key);
    _repo.saveFollowed(followed);
    notifyListeners();
  }

  Player player(String key) => tournament!.players[key]!;
  Ranking? ranking(String key) => rankings?.byKey[key];

  Uri? wikiUrl(String key) {
    final title = player(key).wikiTitle;
    return title == null ? null : wikiPage(title);
  }

  /// Wikipedia-Profil, sonst die Teilnehmerliste im Turnierartikel.
  Uri profileUrl(String key) =>
      wikiUrl(key) ??
      wikiPage(Repository.page).replace(fragment: 'List_of_qualifiers');
}

/// Artikel der englischen Wikipedia.
Uri wikiPage(String title) =>
    Uri.https('en.wikipedia.org', '/wiki/${title.replaceAll(' ', '_')}');

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
