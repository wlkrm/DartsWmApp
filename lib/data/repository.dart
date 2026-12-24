import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'parser.dart';

/// Loads the raw data and keeps the latest copy for offline use.
class Repository {
  Repository(this._prefs, {http.Client? client})
    : _client = client ?? http.Client();

  static const page = '2027 PDC World Darts Championship';
  static const historyPage = 'PDC World Darts Championship';
  static const _historyKey = 'history_json', _historyTimeKey = 'history_time';
  static const _wikiKey = 'wiki_json', _wikiTimeKey = 'wiki_time';
  static const rankingsPage = 'Module:DartsRankings/data/PDC Rankings';
  static const _rankKey = 'rank_json', _rankTimeKey = 'rank_time';

  /// Wikimedia requires contact information in the user agent.
  static const userAgent =
      'DartsWmApp/1.0 (https://github.com/wlkrm/DartsWmApp)';

  final SharedPreferences _prefs;
  final http.Client _client;

  Set<String> get followed => (_prefs.getStringList('followed') ?? []).toSet();
  Future<void> saveFollowed(Set<String> keys) =>
      _prefs.setStringList('followed', keys.toList());

  /// Selected language code, null = device language.
  String? get language => _prefs.getString('language');
  Future<void> saveLanguage(String? code) => code == null
      ? _prefs.remove('language')
      : _prefs.setString('language', code);

  Future<String> _get(Uri uri) async {
    final response = await _client
        // Browsers do not allow a custom user agent.
        .get(
          uri,
          headers: {kIsWeb ? 'Api-User-Agent' : 'User-Agent': userAgent},
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return utf8.decode(response.bodyBytes, allowMalformed: true);
  }

  (Tournament, DateTime)? cachedTournament() {
    final json = _prefs.getString(_wikiKey);
    final time = DateTime.tryParse(_prefs.getString(_wikiTimeKey) ?? '');
    if (json == null || time == null) return null;
    try {
      return (parseTournament(json), time);
    } catch (_) {
      return null;
    }
  }

  Future<String> _wiki(String page, String prop) => _get(
    Uri.https('en.wikipedia.org', '/w/api.php', {
      'action': 'parse',
      'page': page,
      'prop': prop,
      'format': 'json',
      'formatversion': '2',
      'redirects': '1',
      if (kIsWeb) 'origin': '*',
    }),
  );

  Future<Tournament> fetchTournament() async {
    final json = await _wiki(page, 'wikitext|links');
    final result = parseTournament(json);
    await _store(_wikiKey, _wikiTimeKey, json);
    return result;
  }

  /// Last loaded history, or the bundled one.
  Future<History> fallbackHistory() async {
    final json = _prefs.getString(_historyKey);
    if (json != null) {
      try {
        return parseHistory(json);
      } catch (_) {}
    }
    return parseHistory(
      await rootBundle.loadString('assets/history_snapshot.json'),
    );
  }

  Future<History> fetchHistory() async {
    final json = await _wiki(historyPage, 'wikitext');
    final result = parseHistory(json);
    await _store(_historyKey, _historyTimeKey, json);
    return result;
  }

  /// Last loaded ranking, or the bundled one.
  Future<RankingTable> fallbackRankings() async {
    // Earlier versions stored a page from dartsrankings.com here.
    await _prefs.remove('rank_html');
    final json = _prefs.getString(_rankKey);
    if (json != null) {
      try {
        return parseRankings(json);
      } catch (_) {}
    }
    return parseRankings(
      await rootBundle.loadString('assets/rankings_snapshot.json'),
    );
  }

  Future<RankingTable> fetchRankings() async {
    final json = await _wiki(rankingsPage, 'wikitext');
    final result = parseRankings(json);
    await _store(_rankKey, _rankTimeKey, json);
    return result;
  }

  Future<void> _store(String key, String timeKey, String value) async {
    try {
      await _prefs.setString(key, value);
      await _prefs.setString(timeKey, DateTime.now().toIso8601String());
    } catch (_) {
      // Full storage must not prevent the data from being shown.
    }
  }
}
