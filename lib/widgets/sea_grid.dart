import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../game/battleship.dart';
import 'ship_painter.dart';

/// Desenha um mar 8x8 com coordenadas, navios e tiros.
///
/// São três camadas: a água, os navios (um desenho por navio, ocupando todas
/// as suas casas) e, por cima, as casas tocáveis com as marcas dos tiros.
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

  /// No mar do adversário é false: só aparece o que já foi atingido, e o
  /// navio inteiro só depois de afundado.
  final bool showShips;

  static const double _labelSize = 18;

  @override
  Widget build(BuildContext context) {
    final fired = shots.toSet();
    final occupied = {for (final ship in ships) ...ship.cells};
    final sunkShips = [
      for (final ship in ships)
        if (Battleship.isSunk(ship, fired)) ship,
    ];
    final sunk = {for (final ship in sunkShips) ...ship.cells};
    final visible = showShips ? ships : sunkShips;

    Widget label(String text) => Expanded(
      child: Center(
        child: Text(
          text,
          style: const TextStyle(
            fontFamily: GameFont.body,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Sea.steel,
          ),
        ),
      ),
    );

    return AspectRatio(
      aspectRatio: 1,
      child: Column(
        children: [
          SizedBox(
            height: _labelSize,
            child: Row(
              children: [
                const SizedBox(width: _labelSize),
                for (var col = 0; col < boardSize; col++)
                  label(String.fromCharCode(65 + col)),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: _labelSize,
                  child: Column(
                    children: [
                      for (var row = 0; row < boardSize; row++)
                        label('${row + 1}'),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Sea.deep,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Sea.grid, width: 1.5),
                    ),
                    padding: const EdgeInsets.all(1),
                    child: LayoutBuilder(
                      builder: (context, box) => _board(
                        box.maxWidth / boardSize,
                        box.maxHeight / boardSize,
                        fired,
                        occupied,
                        sunk,
                        visible,
                        sunkShips.toSet(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _board(
    double cellW,
    double cellH,
    Set<int> fired,
    Set<int> occupied,
    Set<int> sunk,
    List<Ship> visible,
    Set<Ship> sunkShips,
  ) {
    Widget grid(Widget Function(int cell) build) => Column(
      children: [
        for (var row = 0; row < boardSize; row++)
          Expanded(
            child: Row(
              children: [
                for (var col = 0; col < boardSize; col++)
                  Expanded(child: build(row * boardSize + col)),
              ],
            ),
          ),
      ],
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        // Água, em xadrez suave para parecer ondulação.
        IgnorePointer(child: grid((cell) => _water(cell, fired, occupied))),
        // Navios.
        for (final ship in visible)
          Positioned(
            left: (ship.origin % boardSize) * cellW,
            top: (ship.origin ~/ boardSize) * cellH,
            width: ship.horizontal ? ship.size * cellW : cellW,
            height: ship.horizontal ? cellH : ship.size * cellH,
            child: IgnorePointer(
              child: CustomPaint(
                painter: ShipPainter(
                  type: ship.type,
                  size: ship.size,
                  horizontal: ship.horizontal,
                  sunk: sunkShips.contains(ship),
                ),
              ),
            ),
          ),
        // Casas tocáveis e marcas dos tiros.
        grid((cell) => _cell(cell, fired, occupied, sunk)),
      ],
    );
  }

  Widget _water(int cell, Set<int> fired, Set<int> occupied) {
    final row = cell ~/ boardSize;
    final col = cell % boardSize;
    final hitHidden =
        fired.contains(cell) && occupied.contains(cell) && !showShips;
    final Color color;
    if (hitHidden) {
      color = Sea.fire.withValues(alpha: 0.35);
    } else if (fired.contains(cell) && !occupied.contains(cell)) {
      color = Sea.panel;
    } else {
      color = (row + col).isEven ? Sea.water : const Color(0xFF184766);
    }
    return Container(
      margin: const EdgeInsets.all(0.5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }

  Widget _cell(int cell, Set<int> fired, Set<int> occupied, Set<int> sunk) {
    final (Widget? mark, String description) = switch ((
      fired.contains(cell),
      occupied.contains(cell),
    )) {
      (true, true) when sunk.contains(cell) => (
        const _Mark.sunk(),
        'navio afundado',
      ),
      (true, true) => (const _Mark.hit(), 'acerto'),
      (true, false) => (const _Mark.miss(), 'água'),
      (false, true) when showShips => (null, 'navio'),
      _ => (null, 'vazio'),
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
          margin: const EdgeInsets.all(0.5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
              color: isLast ? Sea.buoy : Sea.grid.withValues(alpha: 0.35),
              width: isLast ? 2.5 : 0.5,
            ),
          ),
          child: mark,
        ),
      ),
    );
  }
}

/// Marca de tiro: respingo na água, fogo no acerto, fumaça no naufrágio.
class _Mark extends StatelessWidget {
  const _Mark.miss() : _kind = 0;
  const _Mark.hit() : _kind = 1;
  const _Mark.sunk() : _kind = 2;

  final int _kind;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: 0.7,
    heightFactor: 0.7,
    child: switch (_kind) {
      0 => const CustomPaint(painter: SplashPainter()),
      1 => const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [Color(0xCCFFB627), Color(0x88FF6B4A), Color(0x00FF6B4A)],
          ),
        ),
        child: FittedBox(
          child: Icon(Icons.local_fire_department, color: Color(0xFFFFE3A3)),
        ),
      ),
      _ => const FittedBox(
        child: Icon(Icons.close_rounded, color: Color(0xDDFFD6CC)),
      ),
    },
  );
}
