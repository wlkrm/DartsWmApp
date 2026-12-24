import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/models.dart';

/// All texts and formats of the app in German and English.
class S {
  const S(this.de);

  /// German on German devices, English otherwise.
  factory S.of(BuildContext context) =>
      S(Localizations.localeOf(context).languageCode == 'de');

  /// The first language applies if the device uses neither of them.
  static const locales = [Locale('en'), Locale('de')];

  final bool de;
  String _t(String german, String english) => de ? german : english;

  // General
  String get appTitle => _t('Darts WM 2026/27', 'World Darts 2026/27');
  String get refresh => _t('Aktualisieren', 'Refresh');
  String get retry => _t('Erneut versuchen', 'Try again');
  String get close => _t('Schließen', 'Close');
  String get searchName => _t('Name suchen', 'Search by name');
  String cannotOpen(Uri url) =>
      _t('Link lässt sich nicht öffnen: $url', 'Could not open link: $url');
  String error(LoadError e) => switch (e) {
    LoadError.connection => _t(
      'Keine Verbindung zur Datenquelle',
      'Cannot reach the data source',
    ),
    LoadError.format => _t(
      'Turnierdaten konnten nicht gelesen werden',
      'Tournament data could not be read',
    ),
  };

  String get language => _t('Sprache', 'Language');
  String get deviceLanguage => _t('Gerätesprache', 'Device language');

  // Navigation
  String get bracket => _t('Baum', 'Bracket');
  String get matches => _t('Spiele', 'Matches');
  String get following => _t('Gefolgt', 'Following');
  String get players => _t('Spieler', 'Players');
  String get history => _t('Historie', 'History');

  // Data status and sources
  String resultsAt(DateTime t, DateTime now) {
    final time = _t('${_time(t)} Uhr', _time(t));
    return '${_t('Ergebnisse', 'Results')}: '
        '${sameDay(t, now) ? time : '${day(t)}, $time'}';
  }

  String rankingAt(DateTime t) =>
      '(Order of Merit): ${_t('Stand', 'as of')} ${day(t)}';
  String get sources => _t('Datenquellen', 'Data sources');
  String get sourcesIntro => _t(
    'Alle Daten stammen von den Autorinnen und Autoren der englischen '
        'Wikipedia und stehen unter CC BY-SA 4.0. Die App liest sie aus, '
        'übersetzt sie teilweise und berechnet daraus Statistiken. Die so '
        'bearbeiteten Daten stehen unter derselben Lizenz.',
    'All data comes from the contributors to the English Wikipedia and is '
        'licensed under CC BY-SA 4.0. The app extracts it, translates parts '
        'of it and derives statistics from it. The adapted data is available '
        'under the same licence.',
  );
  String get sourceTournament =>
      _t('Turnier und Ergebnisse', 'Tournament and results');
  String get ccLicense => _t('Lizenz CC BY-SA 4.0', 'Licence CC BY-SA 4.0');
  Uri get ccLicenseUrl => Uri.https(
    'creativecommons.org',
    '/licenses/by-sa/4.0/deed.${_t('de', 'en')}',
  );
  String get sourcesNote => _t(
    'Ergebnisse erscheinen, sobald sie in der Wikipedia eingetragen sind, '
        'meist kurz nach Spielende. Die Order of Merit enthält das Preisgeld '
        'dieser WM noch nicht. Wer dort nicht geführt wird, hat statt der '
        'Platzierung einen Strich.\n\n'
        'Die App ist kein Angebot der PDC oder der Wikimedia Foundation.',
    'Results appear once they have been entered on Wikipedia, usually shortly '
        'after a match ends. The Order of Merit does not yet include prize '
        'money from this championship. Players without a ranking are shown '
        'with a dash.\n\n'
        'This app is not affiliated with the PDC or the Wikimedia Foundation.',
  );
  String get openSourceLicenses =>
      _t('Open-Source-Lizenzen', 'Open source licences');
  String get codeLicense =>
      _t('Programmcode: MIT-Lizenz', 'Source code: MIT License');

  // Bracket and rounds
  String get wholeBracket => _t('Ganzer Baum', 'Full bracket');
  String quarter(int q) => _t('Viertel $q', 'Quarter $q');
  String get allRounds => _t('Alle Runden', 'All rounds');
  String fromRound(Round r) => _t('ab ${round(r)}', 'from ${round(r)}');
  String setsToWin(int n) => _t('$n Gewinnsätze', 'first to $n sets');
  String round(Round r) => switch (r) {
    Round.first => _t('1. Runde', 'Round 1'),
    Round.second => _t('2. Runde', 'Round 2'),
    Round.third => _t('3. Runde', 'Round 3'),
    Round.fourth => _t('Achtelfinale', 'Last 16'),
    Round.quarter => _t('Viertelfinale', 'Quarter-final'),
    Round.semi => _t('Halbfinale', 'Semi-final'),
    Round.last => _t('Finale', 'Final'),
  };

  // Matches
  String get current => _t('Aktuell', 'Current');
  String get finished => _t('Beendet', 'Finished');
  String get upcoming => _t('Kommend', 'Upcoming');
  String get involving => _t('Beteiligung', 'Player');
  String get matchesWith => _t('Spiele mit …', 'Matches with …');
  String get onlyFollowed => _t('Nur gefolgte', 'Followed only');
  String get allNations => _t('Alle Nationen', 'All nations');
  String get clearFilters => _t('Filter löschen', 'Clear filters');
  String noFilteredMatches(String phase) => _t(
    'Keine Spiele unter „$phase“ passen zu den Filtern.',
    'No matches under “$phase” fit the filters.',
  );
  String noMatches(String phase) => _t(
    'Unter „$phase“ gibt es gerade keine Spiele.',
    'There are no matches under “$phase” right now.',
  );
  String? status(MatchStatus s) => switch (s) {
    MatchStatus.live => _t('Läuft', 'Live'),
    MatchStatus.sessionRunning => _t('Session läuft', 'Session in progress'),
    MatchStatus.resultPending => _t('Ergebnis ausstehend', 'Result pending'),
    _ => null,
  };
  String get open => _t('offen', 'TBD');
  String get winnerOf => _t('Sieger aus ', 'Winner of ');
  String get or => _t(' oder ', ' or ');
  String legsPerSet(List<(int, int)> sets) =>
      '${_t('Legs je Satz', 'Legs per set')}: '
      '${sets.map((s) => score(s.$1, s.$2)).join('   ')}';

  /// Date range for matches without a fixed date, e.g. "27 Dec – 29 Dec".
  String roundWindow(Tournament t, Round round) {
    final d = t.roundDates[round];
    if (d == null) return _t('Termin offen', 'Date TBD');
    final a = _shortDay(d.$1), b = _shortDay(d.$2);
    return a == b ? a : '$a – $b';
  }

  /// Date of a match. Only sessions have fixed times.
  String matchWhen(Tournament t, DartsMatch m) {
    final start = m.sessionStart;
    if (start == null) {
      return '${roundWindow(t, m.round)} · '
          '${_t('genauer Termin offen', 'exact date TBD')}';
    }
    final time = _time(start);
    return '${day(start)} · '
        '${_t('Session ab $time Uhr', 'session from $time')}';
  }

  // Players
  String openProfile(String name) =>
      _t('Profil von $name öffnen', 'Open profile of $name');
  String get follow => _t('Folgen', 'Follow');
  String get unfollow => _t('Nicht mehr folgen', 'Unfollow');
  String get followingNobody => _t(
    'Du folgst noch niemandem.\nTippe unter „Spieler“ auf den Stern.',
    'You are not following anyone yet.\nTap the star under “Players”.',
  );

  /// Short tournament status, e.g. "Eliminated: Round 2".
  String standing(Tournament t, String key) {
    if (t.isChampion(key)) return champion;
    final last = round(t.matchesOf(key).last.round);
    return t.isOut(key)
        ? _t('Ausgeschieden: $last', 'Eliminated: $last')
        : _t('Im Turnier: $last', 'Still in: $last');
  }

  String get champion => _t('Weltmeister', 'World champion');
  String get unranked => _t(
    'Kein Platz in der Order of Merit',
    'Not ranked in the Order of Merit',
  );
  String ranked(Ranking r) => _t(
    'Order of Merit: Platz ${r.rank} · ${_pounds(r.prizePounds)} Preisgeld',
    'Order of Merit: No. ${r.rank} · ${_pounds(r.prizePounds)} prize money',
  );
  String get wikipediaProfile => _t('Wikipedia-Profil', 'Wikipedia profile');
  String get nextMatch => _t('Nächstes Spiel', 'Next match');
  String get pastMatches => _t('Bisherige Spiele', 'Previous matches');
  String get statistics => _t('Turnierstatistik', 'Tournament statistics');
  String get noFinishedMatch =>
      _t('Noch kein Spiel beendet.', 'No finished match yet.');
  String get wins => _t('Siege', 'Wins');
  String wonOf(int won, int played) =>
      _t('$won von $played', '$won of $played');
  String get sets => _t('Sätze', 'Sets');
  String get legs => 'Legs';
  String get averagePerMatch => _t('Ø pro Spiel', 'Avg per match');
  String get bestAverage => _t('Bester Average', 'Best average');
  String average(double v) => _t('Ø ${number(v)}', 'Avg ${number(v)}');

  // History
  String get champions => _t('Weltmeister', 'Champions');
  String get allYears => _t('Alle WMs', 'All years');
  String get nineDarters => _t('9-Darter', '9-darters');
  String championsSince(int year) =>
      _t('Weltmeister seit $year', 'World champions since $year');
  String get finalistsWithoutTitle =>
      _t('Finalisten ohne Titel', 'Finalists without a title');
  String championshipCount(int n) =>
      _t('$n PDC-Weltmeisterschaften', '$n PDC World Championships');
  String nineDarterCount(int n) => _t(
    '$n Neun-Darter bei der WM',
    '$n nine-darters at the World Championship',
  );
  String titles(int n) => _t('$n Titel', n == 1 ? '1 title' : '$n titles');
  String wonYears(List<int> years) =>
      '${_t('Gewonnen', 'Won')}: ${years.join(', ')}';
  String lostFinals(List<int> years) =>
      '${_t('Finale verloren', 'Lost finals')}: ${years.join(', ')}';
  String championship(int year) => _t('WM $year', '$year World Championship');
  String openChampionship(int year) => _t(
    'WM $year auf Wikipedia öffnen',
    'Open the $year World Championship on Wikipedia',
  );
  String nineDarterResult(NineDarter n) => _t(
    'gegen ${n.opponent}, Spiel ${n.won ? 'gewonnen' : 'verloren'}',
    'against ${n.opponent}, match ${n.won ? 'won' : 'lost'}',
  );

  /// Round name from Wikipedia, e.g. "2nd Round".
  String pastRound(String english) {
    final s = english.trim().toLowerCase();
    final n = RegExp(r'^(\d)\w* round').firstMatch(s)?[1];
    if (n != null) return _t('$n. Runde', 'Round $n');
    if (!de) return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
    return switch (s) {
      'quarter-final' => 'Viertelfinale',
      'semi-final' => 'Halbfinale',
      'final' => 'Finale',
      _ => s,
    };
  }

  // Formats
  static const _weekdaysDe = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
  static const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String day(DateTime t) {
    final d = t.toLocal(), w = d.weekday - 1;
    return _t(
      '${_weekdaysDe[w]}, ${d.day}.${d.month}.${d.year}',
      '${_weekdaysEn[w]}, ${d.day} ${_months[d.month - 1]} ${d.year}',
    );
  }

  String _shortDay(DateTime t) {
    final d = t.toLocal();
    return _t('${d.day}.${d.month}.', '${d.day} ${_months[d.month - 1]}');
  }

  String _time(DateTime t) {
    final d = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}';
  }

  String number(double v) {
    final s = v.toStringAsFixed(2);
    return de ? s.replaceAll('.', ',') : s;
  }

  String score(int a, int b) => _t('$a:$b', '$a–$b');

  String _pounds(int pounds) {
    final separator = _t('.', ',');
    return '£${pounds.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => separator)}';
  }
}

bool sameDay(DateTime a, DateTime b) {
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}
