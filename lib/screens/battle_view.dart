import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../game/battleship.dart';
import '../models/room.dart';
import '../widgets/sea_grid.dart';

/// Troca de tiros e resultado da partida.
class BattleView extends StatelessWidget {
  const BattleView({
    super.key,
    required this.room,
    required this.me,
    required this.busy,
    required this.onShoot,
    required this.onRematch,
    required this.onLeave,
  });

  final Room room;
  final int me;
  final bool busy;
  final ValueChanged<int> onShoot;
  final VoidCallback onRematch;
  final VoidCallback onLeave;

  int get _opponent => 3 - me;
  bool get _finished => room.status == RoomStatus.finished;
  bool get _won => room.winner == me;
  bool get _myTurn => !_finished && room.turn == me;

  String get _headline {
    final name = room.nameOf(_opponent);
    if (!_finished) {
      return _myTurn ? 'Sua vez: escolha um alvo' : 'Vez de $name';
    }
    if (room.endReason == 'abandon') {
      return _won ? '$name desistiu. Você venceu!' : 'Você desistiu.';
    }
    return _won ? 'Você venceu!' : '$name venceu.';
  }

  String get _lastShotText {
    final shot = room.lastShot;
    if (shot == null) {
      return _finished ? 'Nenhum tiro foi dado.' : 'A batalha começou.';
    }
    final who = shot.by == me ? 'Você' : room.nameOf(_opponent);
    final cell = Battleship.cellName(shot.cell);
    return switch (shot.result) {
      ShotResult.miss => '$who atirou em $cell: água.',
      ShotResult.hit => '$who acertou em $cell!',
      ShotResult.sunk => '$who afundou: ${shot.shipName}!',
      ShotResult.win => '$who afundou o último navio: ${shot.shipName}!',
    };
  }

  @override
  Widget build(BuildContext context) {
    final shot = room.lastShot;
    final myShots = room.shotsBy(me);
    final theirShots = room.shotsBy(_opponent);
    final myFleet = room.fleetOf(me) ?? const <Ship>[];
    final theirFleet = room.fleetOf(_opponent) ?? const <Ship>[];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _banner(),
        if (_finished) ..._resultActions(),
        const SizedBox(height: 20),
        _SeaHeader(
          title: 'Mar de ${room.nameOf(_opponent)}',
          fleet: theirFleet,
          shots: myShots,
        ),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SeaGrid(
              key: const ValueKey('enemy-sea'),
              ships: theirFleet,
              shots: myShots,
              lastCell: shot?.by == me ? shot?.cell : null,
              // No fim da partida a frota inimiga é revelada.
              showShips: _finished,
              onTap: _myTurn && !busy
                  ? (cell) {
                      if (!myShots.contains(cell)) onShoot(cell);
                    }
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 24),
        _SeaHeader(title: 'Seu mar', fleet: myFleet, shots: theirShots),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: SeaGrid(
              ships: myFleet,
              shots: theirShots,
              lastCell: shot?.by == _opponent ? shot?.cell : null,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Tiros: você ${myShots.length}, adversário ${theirShots.length}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _banner() {
    final bright = _myTurn || (_finished && _won);
    final color = bright ? Sea.night : Sea.foam;
    return Semantics(
      liveRegion: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bright ? Sea.buoy : Sea.panel,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _headline,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(_lastShotText, style: TextStyle(color: color)),
          ],
        ),
      ),
    );
  }

  List<Widget> _resultActions() => [
    const SizedBox(height: 12),
    if (room.leftBy == _opponent)
      const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text('O adversário saiu da sala.', textAlign: TextAlign.center),
      ),
    Row(
      children: [
        Expanded(
          child: FilledButton(
            onPressed: room.leftBy != 0 || busy ? null : onRematch,
            child: const Text('Jogar de novo'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton(
            onPressed: onLeave,
            child: const Text('Sair da sala'),
          ),
        ),
      ],
    ),
  ];
}

/// Título do mar com a situação de cada navio (riscado = afundado).
class _SeaHeader extends StatelessWidget {
  const _SeaHeader({
    required this.title,
    required this.fleet,
    required this.shots,
  });

  final String title;
  final List<Ship> fleet;
  final List<int> shots;

  @override
  Widget build(BuildContext context) {
    final ships = [...fleet]..sort((a, b) => a.type.compareTo(b.type));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Wrap(
          spacing: 12,
          children: [
            for (final ship in ships)
              Text(
                ship.name,
                style: Battleship.isSunk(ship, shots)
                    ? const TextStyle(
                        color: Sea.fire,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: Sea.fire,
                      )
                    : const TextStyle(color: Sea.steel),
              ),
          ],
        ),
      ],
    );
  }
}
