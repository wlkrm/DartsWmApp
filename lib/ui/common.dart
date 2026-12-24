import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'player_page.dart';
import 'strings.dart';

Future<void> openUrl(BuildContext context, Uri url) async {
  final messenger = ScaffoldMessenger.of(context), s = S.of(context);
  var ok = false;
  try {
    ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) {
    messenger.showSnackBar(SnackBar(content: Text(s.cannotOpen(url))));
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
          message: S.of(context).openProfile(player.name),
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
    final s = S.of(context);
    final style = Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    final feeder = AppScope.of(context).tournament!.feeder(match, side);
    if (compact || feeder == null || !feeder.known) {
      return Text(s.open, style: style);
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(s.winnerOf, style: style),
        PlayerLabel(feeder.players[0]!),
        Text(s.or, style: style),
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
      tooltip: on ? S.of(context).unfollow : S.of(context).follow,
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
    final strings = S.of(context), round = strings.round(match.round);
    final muted = text.bodySmall!.copyWith(color: colors.onSurfaceVariant);
    final status = strings.status(match.status(state.now));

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
          if (avg != null) Text(strings.average(avg), style: muted),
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
                        ? '$round · ${strings.matchWhen(state.tournament!, match)}'
                        : round,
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
              Text(strings.legsPerSet(match.sets), style: muted),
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
