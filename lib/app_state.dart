import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data/models.dart';
import 'data/repository.dart';

/// Why the tournament could not be loaded.
enum LoadError { connection, format }

class AppState extends ChangeNotifier {
  AppState(this._repo, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      followed = _repo.followed,
      language = _repo.language;

  final Repository _repo;
  final DateTime Function() _clock;
  final Set<String> followed;

  /// Selected language code, null = device language.
  String? language;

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
    // One after another, as the Wikimedia API etiquette recommends.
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
    // Wikipedia updates the ranking every few days at most.
    final last = _rankingsLoaded;
    if (last != null && now.difference(last) < const Duration(hours: 12)) {
      return;
    }
    try {
      rankings = await _repo.fetchRankings();
      _rankingsLoaded = now;
    } catch (_) {
      // Keep showing the previous data, the header states its date.
    }
  }

  Future<void> _loadHistory() async {
    // Changes only once a year.
    final last = _historyLoaded;
    if (last != null && now.difference(last) < const Duration(hours: 12)) {
      return;
    }
    try {
      history = await _repo.fetchHistory();
      _historyLoaded = now;
    } catch (_) {
      // Keep showing the previous data.
    }
  }

  void toggleFollow(String key) {
    if (!followed.remove(key)) followed.add(key);
    _repo.saveFollowed(followed);
    notifyListeners();
  }

  void setLanguage(String? code) {
    language = code;
    _repo.saveLanguage(code);
    notifyListeners();
  }

  Player player(String key) => tournament!.players[key]!;
  Ranking? ranking(String key) => rankings?.byKey[key];

  Uri? wikiUrl(String key) {
    final title = player(key).wikiTitle;
    return title == null ? null : wikiPage(title);
  }

  /// Wikipedia profile, or the list of qualifiers in the tournament article.
  Uri profileUrl(String key) =>
      wikiUrl(key) ??
      wikiPage(Repository.page).replace(fragment: 'List_of_qualifiers');
}

/// Article on the English Wikipedia.
Uri wikiPage(String title) =>
    Uri.https('en.wikipedia.org', '/wiki/${title.replaceAll(' ', '_')}');

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
