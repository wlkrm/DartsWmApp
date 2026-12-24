import 'dart:convert';
import 'dart:io';

import 'package:darts_wm/data/models.dart';
import 'package:darts_wm/data/parser.dart';
import 'package:darts_wm/ui/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final json = File('test/fixtures/wiki.json').readAsStringSync();
  final t = parseTournament(json);
  final table = parseRankings(
    File('test/fixtures/rankings.json').readAsStringSync(),
  );
  final ranks = table.byKey;

  test('reads all 128 players and 127 matches', () {
    expect(t.players.length, 128);
    expect(t.matches.length, 127);
    expect(t.rounds[0].every((m) => m.known && m.finished), isTrue);
    expect(t.rounds[0].every((m) => m.sessionStart != null), isTrue);
  });

  test('sets and legs match the final score', () {
    for (final m in t.matches.where((m) => m.finished)) {
      final a = m.sets.where((s) => s.$1 > s.$2).length;
      expect([a, m.sets.length - a], m.score, reason: '${m.players}');
      expect(m.averages, everyElement(isNotNull), reason: '${m.players}');
    }
  });

  test('winners appear in the next round', () {
    for (final round in t.rounds.skip(1)) {
      for (final m in round) {
        for (var s = 0; s < 2; s++) {
          final f = t.feeder(m, s)!;
          if (f.finished) expect(m.players[s], f.players[f.winner!]);
        }
      }
    }
  });

  test('Order of Merit: date, prize money and matching', () {
    expect(table.asOf, DateTime(2026, 11, 29));
    expect(ranks.length, 229);
    expect(ranks['lukelittler']!.rank, 1);
    expect(ranks['lukelittler']!.prizePounds, 2947500);
    // 29 participants had no ranking prize money before the championship.
    expect(t.players.keys.where((k) => !ranks.containsKey(k)).length, 29);
    // Wikipedia lists him as Rob or Robert, depending on the page.
    expect(playerKey('Robert Owen'), playerKey('Rob Owen'));
  });

  test('statistics and next match', () {
    final s = t.statsOf('lukelittler');
    expect([s.played, s.won, s.setsWon, s.setsLost], [2, 2, 6, 0]);
    final next = t.nextMatch('lukelittler')!;
    expect(next.round, Round.third);
    expect(next.has('scottwilliams'), isTrue);
    expect(t.isOut('jameswade'), isTrue);
    expect(t.nextMatch('jameswade'), isNull);
  });

  test('start time is GMT, article and country are correct', () {
    final m = t.rounds[0][0];
    expect(m.sessionStart, DateTime.utc(2026, 12, 11, 19));
    expect(t.players['rosssmith']!.wikiTitle, 'Ross Smith (darts player)');
    expect(t.players['lukelittler']!.country, 'ENG');
    expect(t.roundDates[Round.last]!.$1, DateTime.utc(2027, 1, 3, 19));
  });

  test('status depends on score and session start', () {
    final m = DartsMatch(Round.first, 0)
      ..sessionStart = DateTime.utc(2026, 12, 23, 19);
    MatchStatus at(int h) => m.status(DateTime.utc(2026, 12, 23, h));
    expect(at(18), MatchStatus.upcoming);
    expect(at(21), MatchStatus.sessionRunning);
    expect(m.status(DateTime.utc(2026, 12, 24, 9)), MatchStatus.resultPending);
    m.score[0] = 1;
    expect(at(21), MatchStatus.live);
    m.score[0] = 3;
    expect(at(21), MatchStatus.finished);
  });

  test('history: finals, titles and nine-darters', () {
    final h = parseHistory(
      File('test/fixtures/history.json').readAsStringSync(),
    );
    // Every year exactly once, the winner has more sets.
    expect(h.finals.map((f) => f.year), [for (var y = 2026; y >= 1994; y--) y]);
    expect(h.finals.every((f) => f.score.$1 > f.score.$2), isTrue);
    expect(h.finals.every((f) => f.championAverage != null), isTrue);
    final first = h.finals.last;
    expect(first.champion, 'Dennis Priestley');
    expect(first.score, (6, 1));
    expect(first.runnerUpAverage, 85.62);
    expect(first.article, '1994 WDC World Darts Championship');

    final top = h.records.first;
    expect(top.name, 'Phil Taylor');
    expect([top.titles.length, top.lostFinals.length], [14, 5]);
    final littler = h.records.firstWhere((r) => r.name == 'Luke Littler');
    expect(littler.titles, [2025, 2026]);
    expect(littler.lostFinals, [2024]);

    expect(h.nineDarters.length, 16);
    final round = h.nineDarters.last.round;
    expect(const S(true).pastRound(round), 'Viertelfinale');
    expect(const S(false).pastRound(round), 'Quarter-final');
    expect(const S(true).pastRound('2nd Round'), '2. Runde');
    expect(const S(false).pastRound('2nd Round'), 'Round 2');
    expect(h.nineDarters.where((n) => n.won).length, 7);

    final snap = parseHistory(
      File('assets/history_snapshot.json').readAsStringSync(),
    );
    expect(snap.finals.length, h.finals.length);
    expect(snap.nineDarters.length, h.nineDarters.length);
    expect(
      () => parseHistory('{"parse":{"wikitext":""}}'),
      throwsFormatException,
    );
  });

  test('snapshot is readable, broken data throws', () {
    final snap = parseRankings(
      File('assets/rankings_snapshot.json').readAsStringSync(),
    );
    expect(snap.byKey.length, ranks.length);
    expect(
      () => parseRankings('{"parse":{"wikitext":""}}'),
      throwsFormatException,
    );
    expect(() => parseRankings('{"error":{}}'), throwsFormatException);
    expect(
      () => parseTournament(jsonEncode({'error': {}})),
      throwsFormatException,
    );
  });
}
