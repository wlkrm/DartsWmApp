/// Liest Turnier, Historie und Order of Merit aus der englischen Wikipedia.
library;

import 'dart:convert';

import 'models.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

class _Entry {
  _Entry(this.name, this.avg, this.bold, this.country);
  final String? name;
  final String? country;
  final double? avg;
  final bool bold;
}

final _flagRe = RegExp(r'\{\{PDCFlag\|([^{}]*)\}\}');
final _dartScoreRe = RegExp(r'\{\{dart score\|\s*(\d+)\s*\|\s*(\d+)');
final _plainScoreRe = RegExp(r'(\d+)\s*[–-]\s*(\d+)');

_Entry _entry(String cell) {
  final m = _flagRe.firstMatch(cell);
  if (m == null) return _Entry(null, null, false, null);
  String? name, country;
  double? avg;
  var bold = false;
  for (final part in m[1]!.split('|')) {
    final eq = part.indexOf('=');
    if (eq < 0) {
      if (name == null && part.trim().isNotEmpty) name = part.trim();
      continue;
    }
    final value = part.substring(eq + 1).trim();
    switch (part.substring(0, eq).trim()) {
      case 'avg':
        // In der Finalliste stehen Averages in Klammern.
        avg = double.tryParse(value.replaceAll(RegExp('[()]'), ''));
      case 'b':
        bold = value == '1';
      case 'flag':
        country = value;
      case 'txt':
        if (value.isNotEmpty) name = value;
    }
  }
  return _Entry(name, avg, bold, country);
}

(int, int)? _score(String cell) {
  final m =
      _dartScoreRe.firstMatch(cell) ??
      (cell.contains('{{') ? null : _plainScoreRe.firstMatch(cell));
  return m == null ? null : (int.parse(m[1]!), int.parse(m[2]!));
}

String _between(String text, String from, String to) {
  final a = text.indexOf(from);
  if (a < 0) return '';
  final b = text.indexOf(to, a + from.length);
  return text.substring(a + from.length, b < 0 ? text.length : b);
}

class _Slot {
  _Slot(this.number, this.round, this.start);
  final int number;
  final Round round;
  final DateTime start;
  late _Entry a, b;
  (int, int)? score;
  List<(int, int)> sets = [];
}

/// Wikitext ohne Kommentare und Einzelnachweise.
String _clean(String wikitext) => wikitext
    .replaceAll(RegExp('<!--.*?-->', dotAll: true), '')
    .replaceAll(RegExp(r'<ref[^>]*/>'), '')
    .replaceAll(RegExp('<ref.*?</ref>', dotAll: true), '');

Tournament parseTournament(String apiJson) {
  final parse = (jsonDecode(apiJson) as Map)['parse'] as Map?;
  if (parse == null) throw const FormatException('Turnierseite nicht gefunden');
  final text = _clean(parse['wikitext'] as String);

  final players = <String, Player>{};
  // Nur die erste Runde legt Spieler an. Später taucht derselbe Spieler
  // manchmal unter anderem Namen auf ("Rob Owen" / "Robert Owen").
  String? register(_Entry e, {bool create = false}) {
    final name = e.name;
    if (name == null) return null;
    final key = playerKey(name);
    if (create) players.putIfAbsent(key, () => Player(key, name));
    final p = players[key];
    if (p == null) return null;
    // Schreibweise mit Akzenten bevorzugen.
    if (RegExp(r'[^\x00-\x7F]').hasMatch(name)) p.name = name;
    p.country ??= e.country;
    return key;
  }

  final rounds = [
    for (final r in Round.values)
      [for (var i = 0; i < r.matchCount; i++) DartsMatch(r, i)],
  ];

  void readBracket(String block, int firstRound, int section) {
    final re = RegExp(r'\|[ \t]*RD(\d)-(team|score)0*(\d+)[ \t]*=([^\n]*)');
    for (final m in re.allMatches(block)) {
      final r = firstRound + int.parse(m[1]!) - 1;
      if (r >= rounds.length) continue;
      final perSection = firstRound == 0 ? rounds[r].length ~/ 8 : 0;
      final team = int.parse(m[3]!) - 1;
      final i = section * perSection + team ~/ 2;
      if (i >= rounds[r].length) continue;
      final match = rounds[r][i];
      if (m[2] == 'team') {
        final e = _entry(m[4]!);
        match.players[team % 2] = register(e, create: r == 0);
        match.averages[team % 2] = e.avg;
      } else {
        final digits = RegExp(r'\d+').firstMatch(m[4]!)?[0];
        match.score[team % 2] = digits == null ? null : int.parse(digits);
      }
    }
  }

  for (var s = 0; s < 8; s++) {
    readBracket(_between(text, '====Section ${s + 1}====', '\n=='), 0, s);
  }
  readBracket(_between(text, '===Finals===', '\n=='), 4, 0);

  final slots = _parseSchedule(_between(text, '==Schedule==', '\n==Draw=='));
  final dates = <Round, (DateTime, DateTime)>{};
  for (final s in slots) {
    final d = dates[s.round];
    dates[s.round] = d == null
        ? (s.start, s.start)
        : (
            s.start.isBefore(d.$1) ? s.start : d.$1,
            s.start.isAfter(d.$2) ? s.start : d.$2,
          );
  }

  // Runde für Runde: Sieger weiterreichen, dann Spielplan zuordnen.
  for (final round in Round.values) {
    final r = round.index;
    if (r > 0) {
      for (final m in rounds[r]) {
        for (var side = 0; side < 2; side++) {
          final f = rounds[r - 1][m.index * 2 + side];
          if (f.winner != null) m.players[side] = f.players[f.winner!];
        }
      }
    }
    for (final slot in slots.where((s) => s.round == round)) {
      final a = register(slot.a), b = register(slot.b);
      // Je Runde spielt jeder nur einmal, ein bekannter Name genügt.
      final m = rounds[r]
          .where((m) => (a != null && m.has(a)) || (b != null && m.has(b)))
          .firstOrNull;
      if (m == null) continue;
      final flip = a != null ? m.players[0] != a : m.players[0] == b;
      (int, int) orient((int, int) v) => flip ? (v.$2, v.$1) : v;
      final entries = flip ? [slot.b, slot.a] : [slot.a, slot.b];
      m
        ..number = slot.number
        ..sessionStart = slot.start
        ..sets = slot.sets.map(orient).toList();
      final score = slot.score;
      if (score != null && !m.finished) {
        final o = orient(score);
        m.score
          ..[0] = o.$1
          ..[1] = o.$2;
      }
      for (var s = 0; s < 2; s++) {
        m.averages[s] ??= entries[s].avg;
        if (entries[s].bold) m.markedWinner = s;
      }
    }
  }

  // Nationalität aus der Teilnehmerliste.
  for (final m in RegExp(
    r'\{\{flagathlete\|(?:\[\[(?:[^|\]]*\|)?([^\]]+)\]\]|([^|{}]+))\|([A-Z]{3})\}\}',
  ).allMatches(text)) {
    players[playerKey((m[1] ?? m[2])!)]?.country = m[3];
  }

  // Nur Artikel verlinken, die es wirklich gibt.
  final titles = {
    for (final l in (parse['links'] as List? ?? const []))
      if (l['ns'] == 0 && l['exists'] == true)
        playerKey(l['title'] as String): l['title'] as String,
  };
  for (final p in players.values) {
    p.wikiTitle = titles['${p.key}dartsplayer'] ?? titles[p.key];
  }

  if (rounds.first.where((m) => m.known).isEmpty) {
    throw const FormatException('Turnierbaum konnte nicht gelesen werden');
  }
  return Tournament(players, rounds, dates);
}

List<_Slot> _parseSchedule(String text) {
  final slots = <_Slot>[];
  final dayRe = RegExp(r'title=\w+, (\d+) (\w+) (\d{4})\}\}');
  final days = dayRe.allMatches(text).toList();
  for (var d = 0; d < days.length; d++) {
    final day = days[d];
    final body = text.substring(
      day.end,
      d + 1 < days.length ? days[d + 1].start : text.length,
    );
    for (final table in body.split(RegExp(r'\n\|\+')).skip(1)) {
      final time = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(table);
      if (time == null) continue;
      final start = DateTime.utc(
        int.parse(day[3]!),
        _months.indexOf(day[2]!) + 1,
        int.parse(day[1]!),
        int.parse(time[1]!),
        int.parse(time[2]!),
      );
      Round? round;
      for (final row in table.split(RegExp(r'\n\|-')).skip(1)) {
        final head = RegExp(r"\n\|[ \t]*'''(\d+)'''").firstMatch(row);
        if (head == null) continue;
        final cells = row
            .substring(head.end)
            // Leere Parameter in Vorlagen sind keine Zellgrenzen.
            .replaceAllMapped(
              RegExp(r'\{\{[^{}]*\}\}'),
              (m) => m[0]!.replaceAll('||', '|'),
            )
            .split('||')
            .skip(1)
            .toList();
        if (cells.isEmpty) continue;
        final parsed = _round(cells.first);
        if (parsed != null) {
          round = parsed;
          cells.removeAt(0);
        }
        if (round == null || cells.length < 3) continue;
        slots.add(
          _Slot(int.parse(head[1]!), round, start)
            ..a = _entry(cells[0])
            ..score = _score(cells[1])
            ..b = _entry(cells[2])
            ..sets = cells.skip(3).map(_score).nonNulls.toList(),
        );
      }
    }
  }
  return slots;
}

Round? _round(String cell) => switch (cell.split('|').last.trim()) {
  '1' => Round.first,
  '2' => Round.second,
  '3' => Round.third,
  '4' => Round.fourth,
  'QF' => Round.quarter,
  'SF' => Round.semi,
  'F' => Round.last,
  _ => null,
};

/// Finals und Neun-Darter aus dem Übersichtsartikel zur PDC-WM.
History parseHistory(String apiJson) {
  final parse = (jsonDecode(apiJson) as Map)['parse'] as Map?;
  if (parse == null) throw const FormatException('WM-Historie nicht gefunden');
  final text = _clean(parse['wikitext'] as String);
  final linkRe = RegExp(r'\[\[([^|\]]+)\|(\d{4})(?:,\s*([^\]]+))?\]\]');
  List<String> rows(String heading) =>
      _between(text, heading, '\n==').split(RegExp(r'\n\|-'));

  final finals = <PastFinal>[];
  for (final row in rows('==List of finals==')) {
    final link = linkRe.firstMatch(row);
    final flags = _flagRe.allMatches(row).toList();
    if (link == null || flags.length < 2) continue;
    final score = _score(row.substring(flags[0].end, flags[1].start));
    final a = _entry(flags[0][0]!), b = _entry(flags[1][0]!);
    if (score == null || a.name == null || b.name == null) continue;
    finals.add(
      PastFinal(
        year: int.parse(link[2]!),
        article: link[1]!,
        champion: a.name!,
        runnerUp: b.name!,
        score: score,
        championAverage: a.avg,
        runnerUpAverage: b.avg,
      ),
    );
  }
  // Seit 1994 gab es bis 2026 genau 33 Finals.
  if (finals.length < 33) {
    throw const FormatException('WM-Historie konnte nicht gelesen werden');
  }
  finals.sort((a, b) => b.year.compareTo(a.year));

  final nines = <NineDarter>[];
  for (final row in rows('===Nine-dart finishes===')) {
    final link = linkRe.firstMatch(row);
    final flags = _flagRe.allMatches(row).toList();
    if (link == null || link[3] == null || flags.length < 2) continue;
    nines.add(
      NineDarter(
        int.parse(link[2]!),
        _roundName(link[3]!),
        _entry(flags[0][0]!).name!,
        _entry(flags[1][0]!).name!,
        row.substring(flags[1].end).contains('Won'),
      ),
    );
  }
  return History(finals, nines.reversed.toList());
}

String _roundName(String english) {
  final s = english.trim().toLowerCase();
  final n = RegExp(r'^(\d)\w* round').firstMatch(s);
  if (n != null) return '${n[1]}. Runde';
  return switch (s) {
    'quarter-final' => 'Viertelfinale',
    'semi-final' => 'Halbfinale',
    'final' => 'Finale',
    _ => english.trim(),
  };
}

/// Order of Merit aus dem Lua-Datenmodul der Wikipedia.
RankingTable parseRankings(String apiJson) {
  final parse = (jsonDecode(apiJson) as Map)['parse'] as Map?;
  if (parse == null) throw const FormatException('Rangliste nicht gefunden');
  final text = (parse['wikitext'] as String).replaceAll(
    RegExp(r'^\s*--.*$', multiLine: true),
    '',
  );

  final updated = RegExp(r'data\.updated\s*=\s*\{([^}]*)\}')
      .firstMatch(text)?[1];
  String? field(String pattern) =>
      updated == null ? null : RegExp(pattern).firstMatch(updated)?[1];
  final day = field(r'day\s*=\s*(\d+)'), year = field(r'year\s*=\s*(\d{4})');
  final month = _months.indexOf(field(r'''month\s*=\s*['"](\w+)''') ?? '');

  final byKey = {
    for (final m in RegExp(
      r'\{\s*"([^"]+)"\s*,\s*(\d+)\s*,\s*"£([\d,]+)"',
    ).allMatches(_between(text, 'data.rankings', '\n\t}')))
      playerKey(m[1]!): Ranking(
        int.parse(m[2]!),
        int.parse(m[3]!.replaceAll(',', '')),
      ),
  };
  if (day == null || year == null || month < 0 || byKey.length < 64) {
    throw const FormatException('Rangliste konnte nicht gelesen werden');
  }
  return RankingTable(
    byKey,
    asOf: DateTime(int.parse(year), month + 1, int.parse(day)),
  );
}
