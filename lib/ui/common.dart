import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'player_page.dart';

const _weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

String _two(int n) => n.toString().padLeft(2, '0');

String formatDay(DateTime t) {
  final d = t.toLocal();
  return '${_weekdays[d.weekday - 1]}, ${d.day}.${d.month}.${d.year}';
}

String formatTime(DateTime t) {
  final d = t.toLocal();
  return '${_two(d.hour)}:${_two(d.minute)}';
}

String formatNumber(double v, [int digits = 2]) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

bool sameDay(DateTime a, DateTime b) {
  final x = a.toLocal(), y = b.toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// "27.12. – 29.12." für Partien ohne festen Termin.
String roundWindow(Tournament t, Round round) {
  final d = t.roundDates[round];
  if (d == null) return 'Termin offen';
  String day(DateTime t) => '${t.toLocal().day}.${t.toLocal().month}.';
  final a = day(d.$1), b = day(d.$2);
  return a == b ? a : '$a – $b';
}

/// Termin einer Partie. Feste Uhrzeiten gibt es nur für Sessions.
String matchWhen(Tournament t, DartsMatch m) {
  final start = m.sessionStart;
  return start == null
      ? '${roundWindow(t, m.round)} · genauer Termin offen'
      : '${formatDay(start)} · Session ab ${formatTime(start)} Uhr';
}

String? statusLabel(MatchStatus s) => switch (s) {
  MatchStatus.live => 'Läuft',
  MatchStatus.sessionRunning => 'Session läuft',
  MatchStatus.resultPending => 'Ergebnis ausstehend',
  _ => null,
};

Future<void> openUrl(BuildContext context, Uri url) async {
  final messenger = ScaffoldMessenger.of(context);
  var ok = false;
  try {
    ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) {
    messenger.showSnackBar(
      SnackBar(content: Text('Link lässt sich nicht öffnen: $url')),
    );
  }
}

/// Spielername, immer mit Order-of-Merit-Platz in Klammern und Profil-Link.
class PlayerLabel extends StatelessWidget {
  const PlayerLabel(
    this.playerKey, {
    super.key,
    this.bold = false,
    this.style,
    this.tappable = true,
  });

  final String playerKey;
  final bool bold;
  final TextStyle? style;
  final bool tappable;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final player = state.player(playerKey);
    final rank = state.ranking(playerKey)?.rank;
    final url = state.profileUrl(playerKey);
    final base = style ?? Theme.of(context).textTheme.bodyMedium!;
    final name = Text.rich(
      TextSpan(
        text: player.name,
        children: [
          TextSpan(
            text: ' (${rank ?? '–'})',
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: base.copyWith(fontWeight: bold ? FontWeight.w700 : null),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.followed.contains(playerKey))
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Icon(Icons.star, size: 14, color: colors.primary),
          ),
        Flexible(
          child: tappable
              ? InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlayerPage(playerKey),
                    ),
                  ),
                  child: name,
                )
              : name,
        ),
        Tooltip(
          message: 'Profil von ${player.name} öffnen',
          child: InkWell(
            onTap: () => openUrl(context, url),
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(Icons.open_in_new, size: 14, color: colors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

/// Platzhalter für einen noch offenen Gegner.
class OpenOpponent extends StatelessWidget {
  const OpenOpponent(this.match, this.side, {super.key, this.compact = false});
  final DartsMatch match;
  final int side;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final feeder = AppScope.of(context).tournament!.feeder(match, side);
    if (compact || feeder == null || !feeder.known) {
      return Text('offen', style: style);
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Sieger aus ', style: style),
        PlayerLabel(feeder.players[0]!),
        Text(' oder ', style: style),
        PlayerLabel(feeder.players[1]!),
      ],
    );
  }
}

class FollowButton extends StatelessWidget {
  const FollowButton(this.playerKey, {super.key});
  final String playerKey;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final on = state.followed.contains(playerKey);
    return IconButton(
      icon: Icon(on ? Icons.star : Icons.star_border),
      color: on ? Theme.of(context).colorScheme.primary : null,
      tooltip: on ? 'Nicht mehr folgen' : 'Folgen',
      onPressed: () => state.toggleFollow(playerKey),
    );
  }
}

/// Eine Partie mit Ergebnis, Averages und Satzverlauf.
class MatchCard extends StatelessWidget {
  const MatchCard(this.match, {super.key, this.showWhen = true});
  final DartsMatch match;
  final bool showWhen;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final muted = text.bodySmall!.copyWith(color: colors.onSurfaceVariant);
    final status = statusLabel(match.status(state.now));

    Widget side(int s) {
      final key = match.players[s];
      final avg = match.averages[s];
      final won = match.winner == s;
      return Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: key == null
                  ? OpenOpponent(match, s)
                  : PlayerLabel(key, bold: won, style: text.bodyLarge),
            ),
          ),
          if (avg != null) Text('Ø ${formatNumber(avg)}', style: muted),
          SizedBox(
            width: 32,
            child: Text(
              match.score[s]?.toString() ?? '–',
              textAlign: TextAlign.end,
              style: text.titleMedium!.copyWith(
                fontWeight: won ? FontWeight.w800 : FontWeight.w400,
              ),
            ),
          ),
        ],
      );
    }

    return Card.outlined(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    showWhen
                        ? '${match.round.label} · ${matchWhen(state.tournament!, match)}'
                        : match.round.label,
                    style: muted,
                  ),
                ),
                if (status != null)
                  Text(
                    status,
                    style: muted.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            side(0),
            const SizedBox(height: 6),
            side(1),
            if (match.sets.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Legs je Satz: ${match.sets.map((s) => '${s.$1}:${s.$2}').join('   ')}',
                style: muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Begrenzte Lesebreite für große Fenster.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: child,
    ),
  );
}

class EmptyHint extends StatelessWidget {
  const EmptyHint(this.icon, this.text, {super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(40),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 40, color: Theme.of(context).colorScheme.outline),
        const SizedBox(height: 12),
        Text(text, textAlign: TextAlign.center),
      ],
    ),
  );
}
