import 'dart:io';

import 'package:darts_wm/app_state.dart';
import 'package:darts_wm/data/models.dart';
import 'package:darts_wm/data/parser.dart';
import 'package:darts_wm/data/repository.dart';
import 'package:darts_wm/main.dart';
import 'package:darts_wm/ui/matches_page.dart';
import 'package:darts_wm/ui/strings.dart';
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

// Last day of play before Christmas, the last match is still open.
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

    test('player filter only shows matches of the selected players', () {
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

    test('round, nation and followed players', () {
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

    test('open match from today is current', () {
      final current = run(MatchPhase.current);
      expect(current.length, 8);
      expect(current.first.finished, isFalse);
      expect(
        current.where((m) => m.status(now) == MatchStatus.sessionRunning),
        isNotEmpty,
      );
    });
  });

  test(
    'offline: error first, later cached data and follows are kept',
    () async {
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
    },
  );

  test('every player has a profile link', () async {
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

  testWidgets('language choice applies immediately and is remembered', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    Future<AppState> load() async => (await tester.runAsync(() async {
      final s = await makeState();
      await s.start();
      return s;
    }))!;
    Future<void> choose(String tooltip, String item) async {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckedPopupMenuItem<String>, item));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(DartsApp(state: await load()));
    await tester.pumpAndSettle();
    expect(find.text('Baum'), findsOneWidget);
    await choose('Sprache', 'English');
    expect(find.text('Bracket'), findsOneWidget);

    // Restart
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(DartsApp(state: await load()));
    await tester.pumpAndSettle();
    expect(find.text('Bracket'), findsOneWidget);
    await choose('Language', 'Device language');
    expect(find.text('Baum'), findsOneWidget);
    expect((await load()).language, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('finished rounds stay in the bracket', (tester) async {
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
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(DartsApp(state: state));
    await tester.pumpAndSettle();
    // Starts at round 3, rounds 1 and 2 are to its left.
    final third = tester.getTopLeft(find.text('3. Runde')).dx;
    expect(third, inInclusiveRange(0, 110));
    expect(tester.getTopLeft(find.text('1. Runde')).dx, lessThan(third));
    // James Wade was eliminated in round 1.
    expect(
      find.textContaining('James Wade', findRichText: true),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });

  for (final (size, lang) in const [
    (Size(360, 740), 'de'),
    (Size(1280, 800), 'de'),
    (Size(360, 740), 'en'),
    // Other languages fall back to English.
    (Size(1280, 800), 'fr'),
  ]) {
    testWidgets('all views: ${size.width.toInt()} px, $lang', (tester) async {
      final s = S(lang == 'de');
      tester.platformDispatcher.localesTestValue = [Locale(lang)];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      // No German text may be left in English mode.
      void checkLanguage() {
        if (s.de) return;
        final german = RegExp(
          r'\b(Runde|Spiele?r?|Sieger?|Titel|Uhr|gegen|oder|offen|nicht|'
          r'Alle|Baum|Viertel|Sätze|Satz|Weltmeister|Lizenz|WM|Stand)\b',
        );
        for (final w in tester.widgetList<RichText>(
          find.byType(RichText, skipOffstage: false),
        )) {
          expect(w.text.toPlainText(), isNot(matches(german)));
        }
      }

      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = (await tester.runAsync(() async {
        final app = await makeState();
        await app.start();
        return app;
      }))!;
      await tester.pumpWidget(DartsApp(state: state));
      await tester.pumpAndSettle();
      expect(find.textContaining('(1)'), findsWidgets);
      expect(
        find.textContaining(s.day(DateTime(2026, 11, 29))),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip(s.sources));
      await tester.pumpAndSettle();
      expect(find.text(s.ccLicense), findsOneWidget);
      checkLanguage();
      final licenses = find.text(s.openSourceLicenses);
      await tester.ensureVisible(licenses);
      await tester.tap(licenses);
      // The page shows an endless animation while loading.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LicensePage), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.close));
      await tester.pumpAndSettle();

      await tester.tap(find.text(s.matches));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.finished));
      await tester.pumpAndSettle();
      expect(find.textContaining(s.legsPerSet(const [])), findsWidgets);
      checkLanguage();

      await tester.tap(find.text(s.players));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(s.follow).hitTestable().first);
      await tester.pumpAndSettle();
      expect(state.followed, {'lukelittler'});

      await tester.tap(find.text(s.following));
      await tester.pumpAndSettle();
      expect(find.text(s.nextMatch), findsOneWidget);
      checkLanguage();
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
      expect(find.text(s.statistics), findsOneWidget);
      expect(find.text(s.wikipediaProfile), findsOneWidget);
      checkLanguage();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text(s.history));
      await tester.pumpAndSettle();
      expect(find.text(s.titles(14)), findsOneWidget);
      await tester.tap(find.text(s.allYears));
      await tester.pumpAndSettle();
      expect(find.text(s.championship(2026)), findsOneWidget);
      checkLanguage();
      await tester.tap(find.text(s.nineDarters));
      await tester.pumpAndSettle();
      expect(find.text(s.nineDarterCount(16)), findsOneWidget);
      checkLanguage();
      await tester.pumpWidget(const SizedBox());
    });
  }
}
