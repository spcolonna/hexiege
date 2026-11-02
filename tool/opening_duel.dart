// ignore_for_file: avoid_print
// Apertura variada contra la de siempre: mismo nivel, lados y facciones
// alternados. Mide si sortear el turno del Líder le cuesta fuerza a la IA.
// Uso: dart run tool/opening_duel.dart [nivel=normal] [partidas=56]
import 'dart:io';
import 'dart:isolate';

import 'package:hexiege/engine/ai.dart';
import 'package:hexiege/engine/game_state.dart';
import 'package:hexiege/engine/pieces.dart';

/// (victorias variada, victorias fija, sin decidir, turno del Líder de la variada → veces)
typedef Result = (int, int, int, Map<int, int>);

Result play(AiLevel level, int from, int to) {
  var vary = 0, fixed = 0, none = 0;
  final leaderTurn = <int, int>{};
  for (var i = from; i < to; i++) {
    final f = i % 4 < 2 ? [Faction.shaolin, Faction.ninja] : [Faction.ninja, Faction.shaolin];
    final varySeat = i % 2;
    final g = GameState(f[0], f[1]);
    final seen = [<String, int>{}, <String, int>{}];
    int? placedAt;
    for (var ply = 0; ply < 200 && !g.isOver; ply++) {
      final me = g.current;
      final turnNo = g.turnsTaken[me] + 1;
      final ai = AiPlayer(level, seed: i * 1000 + ply, varyOpening: me == varySeat, seen: seen[me]);
      g.play(ai.chooseTurn(g));
      if (me == varySeat && placedAt == null && g.leaderPlaced(me)) placedAt = turnNo;
    }
    if (placedAt != null) leaderTurn[placedAt] = (leaderTurn[placedAt] ?? 0) + 1;
    if (g.winner == null) {
      none++;
    } else if (g.winner == varySeat) {
      vary++;
    } else {
      fixed++;
    }
  }
  return (vary, fixed, none, leaderTurn);
}

Future<void> main(List<String> args) async {
  final level = AiLevel.values.byName(args.isNotEmpty ? args[0] : 'normal');
  final games = args.length > 1 ? int.parse(args[1]) : 56;
  final workers = Platform.numberOfProcessors;
  final chunk = (games / workers).ceil();
  final parts = await Future.wait([
    for (var w = 0; w < workers; w++)
      if (w * chunk < games) Isolate.run(() => play(level, w * chunk, ((w + 1) * chunk).clamp(0, games))),
  ]);
  var vary = 0, fixed = 0, none = 0;
  final turns = <int, int>{};
  for (final (a, b, c, t) in parts) {
    vary += a;
    fixed += b;
    none += c;
    t.forEach((k, v) => turns[k] = (turns[k] ?? 0) + v);
  }
  print('${level.name}: variada $vary · fija $fixed · sin decidir $none');
  print('Líder de la variada en el turno: ${(turns.keys.toList()..sort()).map((k) => '$k→${turns[k]}').join('  ')}');
}
