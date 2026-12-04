import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../game/battleship.dart';
import '../widgets/sea_grid.dart';

/// Fase em que cada jogador posiciona a própria frota.
class PlacementView extends StatefulWidget {
  const PlacementView({
    super.key,
    required this.opponentName,
    required this.opponentReady,
    required this.confirmedFleet,
    required this.busy,
    required this.onConfirm,
  });

  final String opponentName;
  final bool opponentReady;
  final List<Ship>? confirmedFleet;
  final bool busy;
  final ValueChanged<List<Ship>> onConfirm;

  @override
  State<PlacementView> createState() => _PlacementViewState();
}

class _PlacementViewState extends State<PlacementView> {
  List<Ship> _fleet = [];
  int _selected = 0;
  bool _horizontal = true;

  bool _placed(int type) => _fleet.any((s) => s.type == type);

  void _tapCell(int cell) {
    // Tocar em um navio já posicionado o recolhe, para mudar de lugar.
    final existing = Battleship.shipAt(_fleet, cell);
    if (existing != null) {
      setState(() {
        _fleet = _fleet.where((s) => s != existing).toList();
        _selected = existing.type;
        _horizontal = existing.horizontal;
      });
      return;
    }
    final ship = Ship(type: _selected, origin: cell, horizontal: _horizontal);
    if (!Battleship.canPlace(_fleet, ship)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('${ship.name} não cabe aqui. Gire ou mude de casa.'),
            duration: const Duration(seconds: 2),
          ),
        );
      return;
    }
    setState(() {
      _fleet = [..._fleet.where((s) => s.type != _selected), ship];
      // Passa para o próximo navio que falta.
      for (var type = 0; type < fleetTypes.length; type++) {
        if (!_placed(type)) {
          _selected = type;
          break;
        }
      }
    });
  }

  String get _opponentText {
    final name = widget.opponentName;
    if (widget.opponentReady) return '$name já está pronto.';
    if (widget.confirmedFleet != null) return 'Aguardando $name...';
    return '$name também está posicionando.';
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = widget.confirmedFleet;
    final ready = confirmed != null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          ready ? 'Frota confirmada' : 'Posicione sua frota',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(_opponentText, style: const TextStyle(color: Sea.steel)),
        const SizedBox(height: 16),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SeaGrid(
              ships: confirmed ?? _fleet,
              onTap: ready || widget.busy ? null : _tapCell,
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (ready)
          const Center(child: CircularProgressIndicator())
        else
          ..._controls(),
      ],
    );
  }

  List<Widget> _controls() => [
    Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (var type = 0; type < fleetTypes.length; type++)
          ChoiceChip(
            selected: _selected == type,
            showCheckmark: false,
            avatar: _placed(type) ? const Icon(Icons.check, size: 18) : null,
            label: Text('${fleetTypes[type].name} (${fleetTypes[type].size})'),
            onSelected: (_) => setState(() => _selected = type),
          ),
      ],
    ),
    const SizedBox(height: 12),
    Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => setState(() => _horizontal = !_horizontal),
            icon: Icon(_horizontal ? Icons.swap_horiz : Icons.swap_vert),
            label: Text(_horizontal ? 'Horizontal' : 'Vertical'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => setState(() => _fleet = Battleship.randomFleet()),
            icon: const Icon(Icons.casino_outlined),
            label: const Text('Sortear'),
          ),
        ),
      ],
    ),
    const SizedBox(height: 12),
    FilledButton(
      onPressed: Battleship.isValidFleet(_fleet) && !widget.busy
          ? () => widget.onConfirm(_fleet)
          : null,
      child: const Text('Confirmar frota'),
    ),
  ];
}
