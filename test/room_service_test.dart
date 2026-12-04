import 'package:batalha_naval/game/battleship.dart';
import 'package:batalha_naval/models/room.dart';
import 'package:batalha_naval/services/room_service.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const fleet = [
  Ship(type: 0, origin: 0, horizontal: true),
  Ship(type: 1, origin: 8, horizontal: true),
  Ship(type: 2, origin: 16, horizontal: true),
  Ship(type: 3, origin: 24, horizontal: true),
];

Matcher gameError(String text) => throwsA(
  isA<GameException>().having((e) => e.message, 'mensagem', contains(text)),
);

void main() {
  late FakeFirebaseFirestore db;
  late RoomService ana, bia, caio;
  late String code;

  Future<Room> room() async => Room.fromMap(
    code,
    (await db.collection('rooms').doc(code).get()).data()!,
  );

  setUp(() async {
    db = FakeFirebaseFirestore();
    ana = RoomService(uid: 'ana', firestore: db);
    bia = RoomService(uid: 'bia', firestore: db);
    caio = RoomService(uid: 'caio', firestore: db);
    code = await ana.createRoom('Ana');
  });

  Future<void> startBattle() async {
    await bia.joinRoom(code, 'Bia');
    await ana.submitFleet(code, fleet);
    await bia.submitFleet(code, fleet);
  }

  Future<void> anaWins() async {
    for (final cell in fleet.expand((s) => s.cells)) {
      await ana.shoot(code, cell);
    }
  }

  test('entrar: código minúsculo, sala cheia, inexistente e retorno', () async {
    expect((await room()).status, RoomStatus.waiting);
    await bia.joinRoom(' ${code.toLowerCase()} ', 'Bia');
    expect((await room()).status, RoomStatus.placing);
    await expectLater(caio.joinRoom(code, 'Caio'), gameError('cheia'));
    await expectLater(caio.joinRoom('0000', 'Caio'), gameError('não existe'));
    await expectLater(caio.joinRoom('AB', 'Caio'), gameError('4 caracteres'));
    await ana.joinRoom(code, 'Ana');
    await bia.joinRoom(code, 'Bia');
    expect((await room()).names, ('Ana', 'Bia'));
  });

  test('a batalha só começa quando os dois confirmam a frota', () async {
    await bia.joinRoom(code, 'Bia');
    await bia.submitFleet(code, fleet);
    expect((await room()).status, RoomStatus.placing);
    await expectLater(ana.shoot(code, 0), gameError('não está em andamento'));
    await expectLater(
      ana.submitFleet(code, fleet.sublist(1)),
      gameError('Posicione'),
    );
    await ana.submitFleet(code, fleet);
    expect((await room()).status, RoomStatus.playing);
  });

  test('acerto mantém a vez e água passa a vez', () async {
    await startBattle();
    await expectLater(bia.shoot(code, 0), gameError('Aguarde'));
    await ana.shoot(code, 0);
    expect((await room()).turn, 1);
    expect((await room()).lastShot!.shipName, isNull);
    await expectLater(ana.shoot(code, 0), gameError('já atirou'));
    await ana.shoot(code, 63);
    expect((await room()).turn, 2);
    await bia.shoot(code, 24);
    await bia.shoot(code, 25);
    final last = (await room()).lastShot!;
    expect((last.result, last.shipName), (ShotResult.sunk, 'Bote'));
    await expectLater(caio.shoot(code, 5), gameError('não está nesta sala'));
  });

  test('partida completa e revanche com início alternado', () async {
    await startBattle();
    await anaWins();
    var r = await room();
    expect((r.status, r.winner, r.endReason), (RoomStatus.finished, 1, 'win'));
    await expectLater(ana.shoot(code, 63), gameError('não está em andamento'));

    await bia.rematch(code);
    await ana.rematch(code); // segundo toque não reinicia de novo
    r = await room();
    expect((r.status, r.turn, r.winner), (RoomStatus.placing, 2, 0));
    expect(r.fleets, (null, null));
    expect(r.shotsBy(1), isEmpty);
  });

  test('desistir dá a vitória ao outro e impede a revanche', () async {
    await startBattle();
    await bia.leave(code);
    final r = await room();
    expect(
      (r.status, r.winner, r.endReason, r.leftBy),
      (RoomStatus.finished, 1, 'abandon', 2),
    );
    await expectLater(ana.rematch(code), gameError('saiu'));
  });

  test('cancelar antes de alguém entrar apaga a sala', () async {
    await ana.leave(code);
    await expectLater(bia.joinRoom(code, 'Bia'), gameError('não existe'));
  });

  test('o adversário recebe as mudanças em tempo real', () async {
    final seen = <RoomStatus?>[];
    final sub = ana.watch(code).listen((r) => seen.add(r?.status));
    await pumpEventQueue();
    await startBattle();
    await pumpEventQueue();
    await sub.cancel();
    expect(seen.last, RoomStatus.playing);
    expect(seen, contains(RoomStatus.placing));
  });
}
