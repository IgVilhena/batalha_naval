import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/monitoring.dart';

/// Falhas controladas para a demonstração. Só existe fora do modo release.
class CrashlyticsTestScreen extends StatelessWidget {
  const CrashlyticsTestScreen({super.key});

  Future<void> _nonFatal(BuildContext context) async {
    Monitoring.log('Teste: erro não fatal');
    try {
      throw const FormatException('Teste controlado: erro NÃO fatal');
    } on FormatException catch (e, stack) {
      await Monitoring.nonFatal(e, stack, 'Teste controlado');
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Registrado. Feche e reabra o app para enviar.'),
      ),
    );
  }

  void _uncaught() {
    Monitoring.log('Teste: exceção não tratada');
    throw StateError('Teste controlado: exceção não tratada');
  }

  Future<void> _crash(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forçar o crash?'),
        content: const Text(
          'O app vai fechar na hora. Reabra-o para que o '
          'relatório seja enviado ao Firebase.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Forçar crash'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    Monitoring.log('Teste: crash forçado');
    FirebaseCrashlytics.instance.crash();
  }

  @override
  Widget build(BuildContext context) {
    Widget test(
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap,
    ) => Card(
      color: Sea.panel,
      child: ListTile(
        leading: Icon(icon, color: Sea.buoy),
        title: Text(title),
        subtitle: Text(subtitle),
        onTap: onTap,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Testes do Crashlytics')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Use somente em ambiente de desenvolvimento.',
              style: TextStyle(color: Sea.steel),
            ),
            const SizedBox(height: 12),
            test(
              Icons.report_gmailerrorred,
              'Erro não fatal',
              'A exceção é tratada e registrada. O app continua.',
              () => _nonFatal(context),
            ),
            test(
              Icons.error_outline,
              'Exceção não tratada',
              'Capturada pelo tratador global e registrada como fatal. '
                  'A tela continua aberta.',
              _uncaught,
            ),
            test(
              Icons.dangerous_outlined,
              'Crash',
              'Fecha o app na hora.',
              () => _crash(context),
            ),
          ],
        ),
      ),
    );
  }
}
