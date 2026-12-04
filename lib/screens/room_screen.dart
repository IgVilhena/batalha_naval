import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../models/room.dart';
import '../services/monitoring.dart';
import '../services/room_service.dart';
import 'battle_view.dart';
import 'placement_view.dart';

/// Observa a sala e mostra a tela de cada fase.
class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.service, required this.code});

  final RoomService service;
  final String code;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  late final StreamSubscription<Room?> _subscription;
  Room? _room;
  bool _loaded = false;
  bool _busy = false;
  bool _lost = false;
  bool _leaving = false;

  RoomService get _service => widget.service;

  @override
  void initState() {
    super.initState();
    _subscription = _service
        .watch(widget.code)
        .listen(_onRoom, onError: _onError);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  void _onRoom(Room? room) {
    if (!mounted || _leaving) return;
    if (room != null && room.status != _room?.status) {
      Monitoring.setRoom(
        room.code,
        room.numberOf(_service.uid) ?? 0,
        room.status.name,
      );
    }
    setState(() {
      _room = room;
      _loaded = true;
    });
  }

  void _onError(Object error, StackTrace stack) {
    Monitoring.nonFatal(error, stack, 'Falha ao observar a sala');
    if (mounted) setState(() => _lost = true);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on GameException catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  bool get _matchRunning =>
      _room?.status == RoomStatus.placing ||
      _room?.status == RoomStatus.playing;

  Future<void> _leave() async {
    if (_leaving) return;
    if (_matchRunning) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Desistir da partida?'),
          content: const Text('Se você sair agora, o adversário vence.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continuar jogando'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Desistir'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _leaving = true);
    try {
      await _service.leave(widget.code);
    } on GameException {
      // Sem conexão: sai da tela mesmo assim. A falha já foi registrada.
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text('Sala ${widget.code}'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: SizedBox(
            height: 4,
            child: _busy || _leaving ? const LinearProgressIndicator() : null,
          ),
        ),
      ),
      body: SafeArea(child: _body()),
    ),
  );

  Widget _body() {
    if (_lost) {
      return _notice(
        Icons.wifi_off,
        'A conexão com a sala caiu. Volte e entre com o mesmo código.',
      );
    }
    if (_leaving || !_loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    final room = _room;
    final me = room?.numberOf(_service.uid);
    if (room == null || me == null) {
      return _notice(Icons.meeting_room_outlined, 'Esta sala foi encerrada.');
    }
    return switch (room.status) {
      RoomStatus.waiting => _waiting(room),
      RoomStatus.placing => PlacementView(
        opponentName: room.nameOf(3 - me),
        opponentReady: room.fleetOf(3 - me) != null,
        confirmedFleet: room.fleetOf(me),
        busy: _busy,
        onConfirm: (fleet) =>
            _run(() => _service.submitFleet(room.code, fleet)),
      ),
      RoomStatus.playing || RoomStatus.finished => BattleView(
        room: room,
        me: me,
        busy: _busy,
        onShoot: (cell) => _run(() => _service.shoot(room.code, cell)),
        onRematch: () => _run(() => _service.rematch(room.code)),
        onLeave: _leave,
      ),
    };
  }

  Widget _waiting(Room room) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Text('Passe este código para o outro jogador'),
          const SizedBox(height: 16),
          FittedBox(
            child: SelectableText(
              room.code,
              style: const TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.w800,
                letterSpacing: 12,
                color: Sea.buoy,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: room.code));
              if (mounted) _say('Código copiado.');
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copiar código'),
          ),
          const SizedBox(height: 32),
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          const Text('Aguardando o adversário...'),
          const SizedBox(height: 32),
          OutlinedButton(onPressed: _leave, child: const Text('Cancelar sala')),
        ],
      ),
    ),
  );

  Widget _notice(IconData icon, String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Voltar'),
          ),
        ],
      ),
    ),
  );
}
