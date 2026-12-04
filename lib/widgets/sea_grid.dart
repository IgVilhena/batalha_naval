import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../game/battleship.dart';

/// Desenha um mar 8x8 com coordenadas, navios e tiros.
class SeaGrid extends StatelessWidget {
  const SeaGrid({
    super.key,
    this.ships = const [],
    this.shots = const [],
    this.lastCell,
    this.onTap,
    this.showShips = true,
  });

  final List<Ship> ships;
  final List<int> shots;

  /// Casa do último tiro, com contorno.
  final int? lastCell;
  final ValueChanged<int>? onTap;

  /// No mar do adversário é false: só aparece o que já foi atingido.
  final bool showShips;

  @override
  Widget build(BuildContext context) {
    final fired = shots.toSet();
    final occupied = {for (final ship in ships) ...ship.cells};
    final sunk = {
      for (final ship in ships)
        if (Battleship.isSunk(ship, fired)) ...ship.cells,
    };

    Widget label(String text) => Expanded(
      child: Center(
        child: Text(
          text,
          style: const TextStyle(fontSize: 11, color: Sea.steel),
        ),
      ),
    );

    return AspectRatio(
      aspectRatio: 1,
      child: Column(
        children: [
          SizedBox(
            height: 18,
            child: Row(
              children: [
                const SizedBox(width: 18),
                for (var col = 0; col < boardSize; col++)
                  label(String.fromCharCode(65 + col)),
              ],
            ),
          ),
          for (var row = 0; row < boardSize; row++)
            Expanded(
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    child: Column(children: [label('${row + 1}')]),
                  ),
                  for (var col = 0; col < boardSize; col++)
                    Expanded(
                      child: _cell(
                        row * boardSize + col,
                        fired,
                        occupied,
                        sunk,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(int cell, Set<int> fired, Set<int> occupied, Set<int> sunk) {
    final (Color color, Widget? mark, String description) = switch ((
      fired.contains(cell),
      occupied.contains(cell),
    )) {
      (true, true) when sunk.contains(cell) => (
        Sea.wreck,
        const Icon(Icons.close, color: Sea.foam),
        'navio afundado',
      ),
      (true, true) => (
        Sea.fire,
        const Icon(Icons.close, color: Sea.night),
        'acerto',
      ),
      (true, false) => (
        Sea.panel,
        const Icon(Icons.circle, color: Sea.foam, size: 10),
        'água',
      ),
      (false, true) when showShips => (Sea.steel, null, 'navio'),
      _ => (Sea.water, null, 'vazio'),
    };
    final tap = onTap == null ? null : () => onTap!(cell);
    final isLast = cell == lastCell;
    return Semantics(
      label: '${Battleship.cellName(cell)}, $description',
      button: tap != null,
      excludeSemantics: true,
      onTap: tap,
      child: GestureDetector(
        key: ValueKey('cell-$cell'),
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(1.5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isLast ? Sea.buoy : Sea.grid,
              width: isLast ? 2.5 : 0.5,
            ),
          ),
          child: mark == null
              ? null
              : FittedBox(fit: BoxFit.scaleDown, child: mark),
        ),
      ),
    );
  }
}
