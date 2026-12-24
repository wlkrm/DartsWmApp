import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/models.dart';
import 'common.dart';
import 'strings.dart';

class BracketPage extends StatefulWidget {
  const BracketPage({super.key});

  @override
  State<BracketPage> createState() => _BracketPageState();
}

class _BracketPageState extends State<BracketPage> {
  static const cardWidth = 264.0, cardHeight = 96.0;
  static const gapX = 48.0, gapY = 24.0, header = 68.0;

  /// 0 = ganzer Baum, 1–4 = Viertel.
  var _quarter = 0;
  var _from = Round.first;
  final _transform = TransformationController();
  var _positioned = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  /// Früheste Runde mit offenen Partien.
  Round _currentRound(Tournament t) {
    for (final r in Round.values) {
      if (t.rounds[r.index].any((m) => !m.finished)) {
        return r.index > Round.quarter.index ? Round.quarter : r;
      }
    }
    return Round.quarter;
  }

  void _change(VoidCallback f) => setState(() {
    f();
    _transform.value = Matrix4.identity();
  });

  /// Startet bei der aktuellen Runde. Die beendeten Runden bleiben links davon
  /// im Baum, der Rand der vorigen Spalte ist als Hinweis darauf sichtbar.
  void _showCurrentRound(Tournament t) {
    if (_positioned) return;
    _positioned = true;
    final c = _currentRound(t).index;
    if (c == 0) return;
    const peek = 32.0;
    final top = (cardHeight + gapY) * ((1 << c) - 1) / 2;
    _transform.value = Matrix4.translationValues(
      -(c * (cardWidth + gapX) - gapX - peek),
      // Rundentitel sichtbar lassen, solange die erste Partie nah genug ist.
      top < 200 ? 0 : -top,
      0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).tournament!, s = S.of(context);
    _showCurrentRound(t);
    final from = _from;
    final to = _quarter == 0 ? Round.last : Round.quarter;
    final columns = [
      for (var r = from.index; r <= to.index; r++)
        _quarter == 0
            ? t.rounds[r]
            : t.rounds[r].sublist(
                t.rounds[r].length ~/ 4 * (_quarter - 1),
                t.rounds[r].length ~/ 4 * _quarter,
              ),
    ];

    const step = cardHeight + gapY;
    double x(int c) => c * (cardWidth + gapX);
    double y(int c, int i) => header + step * ((1 << c) * (i + .5) - .5);
    final size = Size(
      x(columns.length) - gapX,
      header + step * columns.first.length,
    );

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            spacing: 8,
            children: [
              for (var q = 0; q <= 4; q++)
                ChoiceChip(
                  label: Text(q == 0 ? s.wholeBracket : s.quarter(q)),
                  selected: _quarter == q,
                  onSelected: (_) => _change(() => _quarter = q),
                ),
              const SizedBox(width: 8),
              DropdownButton<Round>(
                value: from,
                underline: const SizedBox.shrink(),
                items: [
                  for (final r in Round.values.take(5))
                    DropdownMenuItem(
                      value: r,
                      child: Text(
                        r == Round.first ? s.allRounds : s.fromRound(r),
                      ),
                    ),
                ],
                onChanged: (r) => _change(() => _from = r!),
              ),
            ],
          ),
        ),
        Expanded(
          child: ClipRect(
            child: InteractiveViewer(
              transformationController: _transform,
              constrained: false,
              minScale: .15,
              maxScale: 2,
              boundaryMargin: const EdgeInsets.all(80),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox.fromSize(
                  size: size,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _Connectors(
                            [for (final c in columns) c.length],
                            x,
                            y,
                            Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                      ),
                      for (var c = 0; c < columns.length; c++) ...[
                        Positioned(
                          left: x(c),
                          top: 4,
                          width: cardWidth,
                          child: _RoundHeader(t, columns[c].first.round),
                        ),
                        for (var i = 0; i < columns[c].length; i++)
                          Positioned(
                            left: x(c),
                            top: y(c, i),
                            width: cardWidth,
                            height: cardHeight,
                            child: _BracketCard(columns[c][i]),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundHeader extends StatelessWidget {
  const _RoundHeader(this.tournament, this.round);
  final Tournament tournament;
  final Round round;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, s = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.round(round), style: text.titleSmall),
        Text(
          '${s.roundWindow(tournament, round)} · ${s.setsToWin(round.setsToWin)}',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _BracketCard extends StatelessWidget {
  const _BracketCard(this.match);
  final DartsMatch match;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final colors = Theme.of(context).colorScheme;
    final highlight = match.players.any(state.followed.contains);
    final running = {
      MatchStatus.live,
      MatchStatus.sessionRunning,
    }.contains(match.status(state.now));

    Widget side(int s) {
      final key = match.players[s];
      final won = match.winner == s;
      return Expanded(
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: key == null
                    ? OpenOpponent(match, s, compact: true)
                    : Opacity(
                        opacity: match.finished && !won ? .65 : 1,
                        child: PlayerLabel(key, bold: won),
                      ),
              ),
            ),
            Text(
              match.score[s]?.toString() ?? '',
              style: TextStyle(
                fontWeight: won ? FontWeight.w800 : FontWeight.w400,
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: highlight ? colors.primaryContainer : colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: running || highlight ? colors.primary : colors.outlineVariant,
          width: running ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              child: MatchCard(match),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Column(children: [side(0), side(1)]),
        ),
      ),
    );
  }
}

class _Connectors extends CustomPainter {
  _Connectors(this.counts, this.x, this.y, this.color);
  final List<int> counts;
  final double Function(int) x;
  final double Function(int, int) y;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const s = _BracketPageState.cardWidth, h = _BracketPageState.cardHeight / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (var c = 0; c + 1 < counts.length; c++) {
      final mid = x(c) + s + _BracketPageState.gapX / 2;
      for (var i = 0; i < counts[c]; i++) {
        canvas.drawPath(
          Path()
            ..moveTo(x(c) + s, y(c, i) + h)
            ..lineTo(mid, y(c, i) + h)
            ..lineTo(mid, y(c + 1, i ~/ 2) + h)
            ..lineTo(x(c + 1), y(c + 1, i ~/ 2) + h),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Connectors old) =>
      old.color != color || old.counts.join() != counts.join();
}
