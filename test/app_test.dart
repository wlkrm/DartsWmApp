import 'dart:io';

import 'package:darts_wm/app_state.dart';
import 'package:darts_wm/data/models.dart';
import 'package:darts_wm/data/parser.dart';
import 'package:darts_wm/data/repository.dart';
import 'package:darts_wm/main.dart';
import 'package:darts_wm/ui/matches_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final wiki = File('test/fixtures/wiki.json').readAsBytesSync();
final wikiAfterRound2 = File('test/fixtures/wiki_after_round2.json')
    .readAsBytesSync();
final historyJson = File('test/fixtures/history.json').readAsBytesSync();
final rankingsJson = File('test/fixtures/rankings.json').readAsBytesSync();

// Letzter Spieltag vor Weihnachten, die letzte Partie ist noch offen.
final now = DateTime.utc(2026, 12, 23, 21, 50);

Future<AppState> makeState({bool offline = false, List<int>? page}) async {
  final repo = Repository(
    await SharedPreferences.getInstance(),
    client: MockClient((r) async {
      if (offline) throw http.ClientException('offline');
      expect(r.url.host, 'en.wikipedia.org');
      expect(r.headers['User-Agent'], contains('github.com/wlkrm/DartsWmApp'));
      return http.Response.bytes(switch (r.url.queryParameters['page']) {
        Repository.rankingsPage => rankingsJson,
        Repository.historyPage => historyJson,
        _ => page ?? wiki,
      }, 200);
    }),
  );
  return AppState(repo, clock: () => now);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Filter', () {
    final t = parseTournament(
      File('test/fixtures/wiki.json').readAsStringSync(),
    );
    List<DartsMatch> run(
      MatchPhase p, [
      MatchFilter f = const MatchFilter(),
      Set<String> followed = const {},
    ]) => f.apply(t, p, followed, now);

    test('Beteiligung zeigt nur Spiele der gewählten Spieler', () {
      final past = run(
        MatchPhase.past,
        const MatchFilter(players: {'lukelittler', 'jameswade'}),
      );
      expect(past.length, 3);
      expect(past.first.round, Round.second);
      expect(
        run(
          MatchPhase.upcoming,
          const MatchFilter(players: {'lukelittler'}),
        ).single.round,
        Round.third,
      );
    });

    test('Runde, Nation und gefolgte Spieler', () {
      expect(
        run(MatchPhase.past, const MatchFilter(round: Round.first)).length,
        64,
      );
      final ger = run(MatchPhase.past, const MatchFilter(country: 'GER'));
      expect(ger, isNotEmpty);
      expect(
        ger.every((m) => m.players.any((k) => t.players[k]!.country == 'GER')),
        isTrue,
      );
      expect(
        run(MatchPhase.past, const MatchFilter(onlyFollowed: true), {
          'jameswade',
        }).length,
        1,
      );
    });

    test('offene Partie von heute ist aktuell', () {
      final current = run(MatchPhase.current);
      expect(current.length, 8);
      expect(current.first.finished, isFalse);
      expect(
        current.where((m) => m.status(now) == MatchStatus.sessionRunning),
        isNotEmpty,
      );
    });
  });

  test('ohne Netz: Fehler, danach letzter Stand und Folgen erhalten', () async {
    final empty = await makeState(offline: true);
    await empty.start();
    expect(empty.tournament, isNull);
    expect(empty.error, isNotNull);
    expect(empty.history!.finals.length, 33);

    final online = await makeState();
    await online.start();
    online.toggleFollow('lukelittler');

    final again = await makeState(offline: true);
    await again.start();
    expect(again.tournament!.players.length, 128);
    expect(again.rankings!.asOf, DateTime(2026, 11, 29));
    expect(again.followed, {'lukelittler'});
    expect(again.error, isNotNull);
  });

  test('jeder Spieler hat einen Profil-Link', () async {
    final s = await makeState();
    await s.start();
    for (final k in s.tournament!.players.keys) {
      expect(s.profileUrl(k).host, 'en.wikipedia.org', reason: k);
    }
    expect(
      '${s.profileUrl('rosssmith')}',
      'https://en.wikipedia.org/wiki/Ross_Smith_(darts_player)',
    );
  });

  testWidgets('beendete Runden bleiben im Turnierbaum', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = (await tester.runAsync(() async {
      final s = await makeState(page: wikiAfterRound2);
      await s.start();
      return s;
    }))!;
    expect(state.tournament!.rounds[1].every((m) => m.finished), isTrue);
    await tester.pumpWidget(DartsApp(state: state));
    await tester.pumpAndSettle();
    // Startet bei Runde 3, Runde 1 und 2 liegen links davon.
    final third = tester.getTopLeft(find.text('3. Runde')).dx;
    expect(third, inInclusiveRange(0, 110));
    expect(tester.getTopLeft(find.text('1. Runde')).dx, lessThan(third));
    // James Wade ist in Runde 1 ausgeschieden.
    expect(
      find.textContaining('James Wade', findRichText: true),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  for (final size in const [Size(360, 740), Size(1280, 800)]) {
    testWidgets('alle Ansichten bei ${size.width.toInt()} px', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = (await tester.runAsync(() async {
        final s = await makeState();
        await s.start();
        return s;
      }))!;
      await tester.pumpWidget(DartsApp(state: state));
      await tester.pumpAndSettle();
      expect(find.textContaining('(1)'), findsWidgets);
      expect(find.textContaining('29.11.2026'), findsOneWidget);

      await tester.tap(find.byTooltip('Datenquellen'));
      await tester.pumpAndSettle();
      expect(find.text('Lizenz CC BY-SA 4.0'), findsOneWidget);
      await tester.tap(find.text('Schließen'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Spiele'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beendet'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Legs je Satz'), findsWidgets);

      await tester.tap(find.text('Spieler'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Folgen').hitTestable().first);
      await tester.pumpAndSettle();
      expect(state.followed, {'lukelittler'});

      await tester.tap(find.text('Gefolgt'));
      await tester.pumpAndSettle();
      expect(find.text('Nächstes Spiel'), findsOneWidget);
      expect(
        find.textContaining('Scott Williams', findRichText: true).hitTestable(),
        findsWidgets,
      );

      await tester.tap(
        find
            .textContaining('Luke Littler', findRichText: true)
            .hitTestable()
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Turnierstatistik'), findsOneWidget);
      expect(find.text('Wikipedia-Profil'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Historie'));
      await tester.pumpAndSettle();
      expect(find.text('14 Titel'), findsOneWidget);
      await tester.tap(find.text('Alle WMs'));
      await tester.pumpAndSettle();
      expect(find.text('WM 2026'), findsOneWidget);
      await tester.tap(find.text('9-Darter'));
      await tester.pumpAndSettle();
      expect(find.text('16 Neun-Darter bei der WM'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
