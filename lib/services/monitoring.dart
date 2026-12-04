import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Único ponto do app que fala com o Firebase Crashlytics.
class Monitoring {
  static FirebaseCrashlytics? _crashlytics;

  /// Liga os capturadores globais de erro. Chamado depois do Firebase iniciar.
  static void start() {
    final crashlytics = FirebaseCrashlytics.instance;
    _crashlytics = crashlytics;

    // Erros do Flutter (build, layout, gestos): registrados como fatais.
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      crashlytics.recordFlutterFatalError(details);
    };

    // Erros assíncronos que ninguém tratou: registrados como fatais.
    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }

  /// O uid é anônimo, gerado pelo Firebase. Nenhum dado pessoal é enviado.
  static void setUser(String uid) => _crashlytics?.setUserIdentifier(uid);

  /// Contexto da partida, anexado a todo relatório de erro.
  static void setRoom(String code, int player, String status) {
    _crashlytics
      ?..setCustomKey('sala', code)
      ..setCustomKey('jogador', player)
      ..setCustomKey('status_da_sala', status);
  }

  /// Histórico do que aconteceu antes da falha (aba Registros do console).
  static void log(String message) => _crashlytics?.log(message);

  /// Erro tratado: o app continua funcionando.
  static Future<void> nonFatal(Object error, StackTrace stack, String reason) =>
      _crashlytics?.recordError(error, stack, reason: reason) ??
      Future<void>.value();
}
