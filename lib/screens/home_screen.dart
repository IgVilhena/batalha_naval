import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/room_service.dart';
import '../widgets/ship_painter.dart';
import 'crashlytics_test_screen.dart';
import 'room_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.service});

  final RoomService service;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _enter(Future<String> Function(String name) action) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final typed = _name.text.trim();
    try {
      final code = await action(typed.isEmpty ? 'Capitão' : typed);
      if (!mounted) return;
      _code.clear();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoomScreen(service: widget.service, code: code),
        ),
      );
    } on GameException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _create() => _enter(widget.service.createRoom);

  void _join() => _enter((name) => widget.service.joinRoom(_code.text, name));

  void _showRules() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Como jogar'),
      content: const SingleChildScrollView(
        child: Text(
          '1. Um jogador cria a sala e passa o código. O outro entra com '
          'ele em outro aparelho.\n\n'
          '2. Cada um posiciona 4 navios no próprio mar: porta-aviões (4 '
          'casas), cruzador (3), submarino (3) e bote (2).\n\n'
          '3. Na sua vez, toque em uma casa do mar inimigo para atirar. '
          'Acertou, atira de novo. Deu água, passa a vez.\n\n'
          '4. Vence quem afundar toda a frota inimiga primeiro.\n\n'
          '5. Sair durante a partida conta como desistência. Se o app '
          'fechar sem querer, entre de novo com o mesmo código.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Regras',
            icon: const Icon(Icons.help_outline),
            onPressed: _showRules,
          ),
          // Testes de falha só existem em builds de desenvolvimento.
          if (!kReleaseMode)
            IconButton(
              tooltip: 'Testes do Crashlytics',
              icon: const Icon(Icons.bug_report_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CrashlyticsTestScreen(),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: SizedBox(
                      width: 220,
                      height: 55,
                      child: CustomPaint(
                        painter: ShipPainter(
                          type: 0,
                          size: 4,
                          horizontal: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'BATALHA\nNAVAL',
                    textAlign: TextAlign.center,
                    style: GameFont.title(44, color: Sea.buoy),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Multiplayer · 2 jogadores',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: Sea.steel,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _name,
                    maxLength: 16,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Seu apelido',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _busy ? null : _create,
                    icon: const Icon(Icons.add),
                    label: const Text('Criar sala'),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _code,
                    maxLength: RoomService.codeLength,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      letterSpacing: 8,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Código da sala',
                      counterText: '',
                    ),
                    onSubmitted: (_) => _join(),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _join,
                    icon: const Icon(Icons.login),
                    label: const Text('Entrar na sala'),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 4,
                    child: _busy ? const LinearProgressIndicator() : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
