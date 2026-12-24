/// Datenmodell: Spieler, Partien und der komplette Turnierstand.
library;

const _folds = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'ą': 'a',
  'č': 'c',
  'ć': 'c',
  'ç': 'c',
  'ď': 'd',
  'đ': 'd',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'ě': 'e',
  'ę': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ł': 'l',
  'ľ': 'l',
  'ñ': 'n',
  'ń': 'n',
  'ň': 'n',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ø': 'o',
  'ő': 'o',
  'ř': 'r',
  'š': 's',
  'ś': 's',
  'ş': 's',
  'ß': 'ss',
  'ť': 't',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ů': 'u',
  'ű': 'u',
  'ý': 'y',
  'ž': 'z',
  'ź': 'z',
  'ż': 'z',
  'æ': 'ae',
  'œ': 'oe',
};

/// Vergleichsschlüssel ohne Akzente und Sonderzeichen. Die Quellen schreiben
/// Namen verschieden ("Suljović" / "Suljovic", "de Zwaan" / "De Zwaan").
String playerKey(String name) {
  final key = name
      .toLowerCase()
      .split('')
      .map((c) => _folds[c] ?? c)
      .join()
      .replaceAll(RegExp('[^a-z0-9]'), '');
  return _aliases[key] ?? key;
}

/// Spieler, die Wikipedia je nach Seite unter zwei Vornamen führt.
const _aliases = {'robertowen': 'robowen'};

enum Round {
  first('1. Runde', 3),
  second('2. Runde', 3),
  third('3. Runde', 4),
  fourth('Achtelfinale', 4),
  quarter('Viertelfinale', 5),
  semi('Halbfinale', 6),
  last('Finale', 7);

  const Round(this.label, this.setsToWin);
  final String label;
  final int setsToWin;

  int get matchCount => 64 >> index;
}

class Ranking {
  const Ranking(this.rank, this.prizePounds);
  final int rank;
  final int prizePounds;
}

class RankingTable {
  const RankingTable(this.byKey, {required this.asOf});
  final Map<String, Ranking> byKey;

  /// Tag, für den Wikipedia die Rangliste angibt.
  final DateTime asOf;
}

class Player {
  Player(this.key, this.name);
  final String key;
  String name;
  String? country;
  String? wikiTitle;
}

enum MatchStatus { finished, live, sessionRunning, resultPending, upcoming }

class DartsMatch {
  DartsMatch(this.round, this.index);

  final Round round;

  /// Position im Turnierbaum innerhalb der Runde, ab 0.
  final int index;

  final List<String?> players = [null, null];
  final List<int?> score = [null, null];
  final List<double?> averages = [null, null];

  /// Gewonnene Legs je Satz.
  List<(int, int)> sets = [];

  /// Beginn der Session (UTC), nicht der einzelnen Partie.
  DateTime? sessionStart;
  int? number;

  /// Explizit markierter Sieger, etwa bei kampfloser Aufgabe.
  int? markedWinner;

  bool get known => players[0] != null && players[1] != null;
  bool has(String key) => players[0] == key || players[1] == key;
  int sideOf(String key) => players[0] == key ? 0 : 1;

  int? get winner {
    for (var s = 0; s < 2; s++) {
      if ((score[s] ?? 0) >= round.setsToWin) return s;
    }
    return markedWinner;
  }

  bool get finished => winner != null;

  MatchStatus status(DateTime now) {
    if (finished) return MatchStatus.finished;
    if ((score[0] ?? 0) + (score[1] ?? 0) > 0 || sets.isNotEmpty) {
      return MatchStatus.live;
    }
    final start = sessionStart;
    if (start == null || now.isBefore(start)) return MatchStatus.upcoming;
    return now.difference(start) < const Duration(hours: 6)
        ? MatchStatus.sessionRunning
        : MatchStatus.resultPending;
  }
}

class PlayerStats {
  int played = 0, won = 0, setsWon = 0, setsLost = 0, legsWon = 0, legsLost = 0;
  final List<double> averages = [];

  double? get meanAverage => averages.isEmpty
      ? null
      : averages.reduce((a, b) => a + b) / averages.length;
  double? get bestAverage =>
      averages.isEmpty ? null : averages.reduce((a, b) => a > b ? a : b);
}

class Tournament {
  Tournament(this.players, this.rounds, this.roundDates);

  final Map<String, Player> players;

  /// rounds[r][i] speist rounds[r + 1][i ~/ 2] auf Seite i % 2.
  final List<List<DartsMatch>> rounds;

  /// Erster und letzter Spieltag je Runde (UTC).
  final Map<Round, (DateTime, DateTime)> roundDates;

  Iterable<DartsMatch> get matches => rounds.expand((r) => r);

  List<DartsMatch> matchesOf(String key) =>
      matches.where((m) => m.has(key)).toList();

  DartsMatch? nextMatch(String key) {
    for (final m in matches) {
      if (m.has(key) && !m.finished) return m;
    }
    return null;
  }

  /// Die Partie, die den Gegner für [side] von [m] liefert.
  DartsMatch? feeder(DartsMatch m, int side) =>
      m.round.index == 0 ? null : rounds[m.round.index - 1][m.index * 2 + side];

  bool isOut(String key) =>
      matches.any((m) => m.has(key) && m.finished && !_won(m, key));

  bool isChampion(String key) {
    final f = rounds.last.single;
    return f.finished && _won(f, key);
  }

  bool _won(DartsMatch m, String key) => m.winner == m.sideOf(key);

  PlayerStats statsOf(String key) {
    final s = PlayerStats();
    for (final m in matchesOf(key)) {
      final me = m.sideOf(key);
      final avg = m.averages[me];
      if (!m.finished) continue;
      s.played++;
      if (m.winner == me) s.won++;
      s.setsWon += m.score[me] ?? 0;
      s.setsLost += m.score[1 - me] ?? 0;
      for (final (a, b) in m.sets) {
        s.legsWon += me == 0 ? a : b;
        s.legsLost += me == 0 ? b : a;
      }
      if (avg != null) s.averages.add(avg);
    }
    return s;
  }
}

/// Ein früheres WM-Finale.
class PastFinal {
  const PastFinal({
    required this.year,
    required this.article,
    required this.champion,
    required this.runnerUp,
    required this.score,
    this.championAverage,
    this.runnerUpAverage,
  });

  final int year;

  /// Titel des Wikipedia-Artikels zu dieser WM.
  final String article;
  final String champion, runnerUp;
  final (int, int) score;
  final double? championAverage, runnerUpAverage;
}

class NineDarter {
  const NineDarter(this.year, this.round, this.player, this.opponent, this.won);
  final int year;
  final String round, player, opponent;

  /// Ob der Werfer die Partie gewonnen hat.
  final bool won;
}

/// Finalbilanz eines Spielers, Jahre aufsteigend.
class FinalRecord {
  FinalRecord(this.name);
  final String name;
  final List<int> titles = [], lostFinals = [];
}

class History {
  const History(this.finals, this.nineDarters);

  /// Neueste zuerst.
  final List<PastFinal> finals;
  final List<NineDarter> nineDarters;

  /// Alle Finalisten: meiste Titel, dann meiste Finals, dann frühester Erfolg.
  List<FinalRecord> get records {
    final byKey = <String, FinalRecord>{};
    FinalRecord of(String name) =>
        byKey.putIfAbsent(playerKey(name), () => FinalRecord(name));
    for (final f in finals.reversed) {
      of(f.champion).titles.add(f.year);
      of(f.runnerUp).lostFinals.add(f.year);
    }
    int first(FinalRecord r) => [...r.titles, ...r.lostFinals].first;
    return byKey.values.toList()..sort((a, b) {
      var c = b.titles.length.compareTo(a.titles.length);
      if (c == 0) c = b.lostFinals.length.compareTo(a.lostFinals.length);
      return c != 0 ? c : first(a).compareTo(first(b));
    });
  }
}
