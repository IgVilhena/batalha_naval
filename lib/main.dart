import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'screens/home_screen.dart';
import 'services/monitoring.dart';
import 'services/room_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BattleshipApp());
}

class BattleshipApp extends StatelessWidget {
  const BattleshipApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Batalha Naval',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: const StartScreen(),
  );
}

/// Inicia o Firebase e identifica o jogador antes de abrir o jogo.
class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  late Future<RoomService> _ready = _start();

  Future<RoomService> _start() async {
    // No Android, a configuração vem de android/app/google-services.json.
    await Firebase.initializeApp();
    Monitoring.start();
    // Login anônimo: dá um identificador estável sem pedir dados pessoais.
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    Monitoring.setUser(user.uid);
    return RoomService(uid: user.uid);
  }

  String _explain(Object? error) {
    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'network-request-failed' =>
          'Sem internet. Conecte o aparelho e tente de novo.',
        'operation-not-allowed' || 'admin-restricted-operation' =>
          'Ative o provedor "Anônimo" em Firebase > Authentication.',
        _ => 'Não foi possível identificar o jogador (${error.code}).',
      };
    }
    return 'Não foi possível iniciar o Firebase.\n$error';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _ready,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final service = snapshot.data;
      if (service != null) return HomeScreen(service: service);
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.cloud_off, size: 48),
                  const SizedBox(height: 16),
                  Text(_explain(snapshot.error), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => setState(() {
                      _ready = _start();
                    }),
                    child: const Text('Tentar de novo'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
