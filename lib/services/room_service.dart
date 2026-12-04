import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../game/battleship.dart';
import '../models/room.dart';
import 'monitoring.dart';

/// Problema esperado (regra do jogo ou conexão), com texto pronto para a tela.
class GameException implements Exception {
  const GameException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Lê e altera a sala no Firestore.
///
/// Toda alteração é uma transação: ela lê a sala, confere as regras e grava
/// tudo de uma vez. Se a sala mudar nesse meio-tempo, o Firestore descarta a
/// gravação e repete a transação com os dados novos. Por isso os dois
/// aparelhos nunca ficam com estados diferentes.
class RoomService {
  RoomService({required this.uid, FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;

  static const codeLength = 4;

  // Sem 0/O, 1/I/L, que se confundem na hora de ditar o código.
  static const _codeChars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const _timeout = Duration(seconds: 15);

  DocumentReference<Map<String, dynamic>> _ref(String code) =>
      _db.collection('rooms').doc(code);

  /// Emite a sala a cada mudança feita por qualquer jogador; null se apagada.
  Stream<Room?> watch(String code) => _ref(code).snapshots().map((snap) {
    final data = snap.data();
    return data == null ? null : Room.fromMap(code, data);
  });

  Future<String> createRoom(String name) async {
    final random = Random();
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = List.generate(
        codeLength,
        (_) => _codeChars[random.nextInt(_codeChars.length)],
      ).join();
      final created = await _transaction('createRoom', code, (tx, data) {
        if (data != null) return false; // código em uso: sorteia outro
        tx.set(_ref(code), {
          'status': RoomStatus.waiting.name,
          'p1Uid': uid,
          'p1Name': name,
          'p2Uid': null,
          'p2Name': null,
          'fleet1': null,
          'fleet2': null,
          'shots1': <int>[],
          'shots2': <int>[],
          'turn': 1,
          'starter': 1,
          'winner': 0,
          'endReason': null,
          'leftBy': 0,
          'lastShot': null,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (created) {
        Monitoring.log('Sala $code criada');
        return code;
      }
    }
    throw const GameException('Não foi possível criar a sala. Tente de novo.');
  }

  /// Entra na sala e devolve o código normalizado. Quem já participa dela
  /// (por exemplo, reabriu o app no meio da partida) simplesmente volta.
  Future<String> joinRoom(String typedCode, String name) async {
    final code = typedCode.trim().toUpperCase();
    if (code.length != codeLength) {
      throw const GameException('O código da sala tem 4 caracteres.');
    }
    await _transaction('joinRoom', code, (tx, data) {
      if (data == null) throw GameException('A sala $code não existe.');
      final room = Room.fromMap(code, data);
      if (room.numberOf(uid) != null) return;
      if (room.status != RoomStatus.waiting) {
        throw const GameException('Esta sala já está cheia.');
      }
      tx.update(_ref(code), {
        'p2Uid': uid,
        'p2Name': name,
        'status': RoomStatus.placing.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    Monitoring.log('Entrou na sala $code');
    return code;
  }

  /// Confirma a frota. A batalha começa quando os dois confirmarem.
  Future<void> submitFleet(String code, List<Ship> fleet) async {
    if (!Battleship.isValidFleet(fleet)) {
      throw const GameException('Posicione todos os navios.');
    }
    await _transaction('submitFleet', code, (tx, data) {
      final (room, me) = _asPlayer(code, data);
      if (room.status != RoomStatus.placing) {
        throw const GameException('A fase de posicionamento já acabou.');
      }
      if (room.fleetOf(me) != null) return;
      final opponentReady = room.fleetOf(3 - me) != null;
      tx.update(_ref(code), {
        'fleet$me': fleet.map((s) => s.toMap()).toList(),
        if (opponentReady) 'status': RoomStatus.playing.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    Monitoring.log('Frota confirmada (sala $code)');
  }

  Future<void> shoot(String code, int cell) async {
    await _transaction('shoot', code, (tx, data) {
      final (room, me) = _asPlayer(code, data);
      if (room.status != RoomStatus.playing) {
        throw const GameException('A batalha não está em andamento.');
      }
      if (room.turn != me) throw const GameException('Aguarde a sua vez.');
      final shots = room.shotsBy(me);
      if (cell < 0 || cell >= cellCount || shots.contains(cell)) {
        throw const GameException('Você já atirou nesta casa.');
      }

      final outcome = Battleship.shoot(room.fleetOf(3 - me)!, shots, cell);
      tx.update(_ref(code), {
        'shots$me': [...shots, cell],
        'lastShot': {
          'by': me,
          'cell': cell,
          'result': outcome.result.name,
          // Só revela o nome do navio quando ele afunda.
          'ship':
              outcome.result == ShotResult.sunk ||
                  outcome.result == ShotResult.win
              ? outcome.ship!.name
              : null,
        },
        if (!outcome.isHit) 'turn': 3 - me, // acertou: atira de novo
        if (outcome.result == ShotResult.win) ...{
          'status': RoomStatus.finished.name,
          'winner': me,
          'endReason': 'win',
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    Monitoring.log('Tiro em ${Battleship.cellName(cell)} (sala $code)');
  }

  /// Nova rodada na mesma sala. Quem começa alterna.
  Future<void> rematch(String code) async {
    await _transaction('rematch', code, (tx, data) {
      final (room, _) = _asPlayer(code, data);
      if (room.leftBy != 0) {
        throw const GameException('O adversário saiu da sala.');
      }
      if (room.status != RoomStatus.finished) return; // o outro já reiniciou
      final starter = 3 - room.starter;
      tx.update(_ref(code), {
        'status': RoomStatus.placing.name,
        'fleet1': null,
        'fleet2': null,
        'shots1': <int>[],
        'shots2': <int>[],
        'turn': starter,
        'starter': starter,
        'winner': 0,
        'endReason': null,
        'lastShot': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    Monitoring.log('Revanche (sala $code)');
  }

  /// Sai da sala. Com a partida em andamento, conta como desistência.
  Future<void> leave(String code) async {
    await _transaction('leave', code, (tx, data) {
      if (data == null) return;
      final room = Room.fromMap(code, data);
      final me = room.numberOf(uid);
      if (me == null) return;
      switch (room.status) {
        case RoomStatus.waiting:
          tx.delete(_ref(code));
        case RoomStatus.placing || RoomStatus.playing:
          tx.update(_ref(code), {
            'status': RoomStatus.finished.name,
            'winner': 3 - me,
            'endReason': 'abandon',
            'leftBy': me,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        case RoomStatus.finished:
          if (room.leftBy != 0) return;
          tx.update(_ref(code), {
            'leftBy': me,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      }
    });
    Monitoring.log('Saiu da sala $code');
  }

  (Room, int) _asPlayer(String code, Map<String, dynamic>? data) {
    if (data == null) throw const GameException('A sala foi encerrada.');
    final room = Room.fromMap(code, data);
    final me = room.numberOf(uid);
    if (me == null) throw const GameException('Você não está nesta sala.');
    return (room, me);
  }

  /// Executa [action] numa transação. Falhas do Firestore viram um erro não
  /// fatal no Crashlytics e uma mensagem amigável para o jogador.
  Future<T> _transaction<T>(
    String operation,
    String code,
    T Function(Transaction tx, Map<String, dynamic>? data) action,
  ) async {
    // Regras do jogo saem como valor, pois uma exceção dentro da transação
    // pode ser convertida pelo plugin e perder a mensagem.
    GameException? ruleError;
    try {
      final result = await _db
          .runTransaction<T?>((tx) async {
            ruleError = null;
            final snap = await tx.get(_ref(code));
            try {
              return action(tx, snap.data());
            } on GameException catch (e) {
              ruleError = e;
              return null;
            }
          })
          .timeout(_timeout);
      if (ruleError != null) throw ruleError!;
      return result as T;
    } on FirebaseException catch (e, stack) {
      await Monitoring.nonFatal(e, stack, 'Falha no Firestore em $operation');
      throw GameException(switch (e.code) {
        'unavailable' || 'deadline-exceeded' =>
          'Sem conexão com o servidor. Verifique a internet.',
        'permission-denied' =>
          'O Firestore negou o acesso. Confira as regras publicadas.',
        'not-found' => 'O banco Firestore ainda não foi criado.',
        'aborted' => 'A sala mudou ao mesmo tempo. Tente de novo.',
        _ => 'Erro de comunicação (${e.code}). Tente de novo.',
      });
    } on TimeoutException catch (e, stack) {
      await Monitoring.nonFatal(e, stack, 'Tempo esgotado em $operation');
      throw const GameException(
        'O servidor demorou a responder. Verifique a internet.',
      );
    }
  }
}
