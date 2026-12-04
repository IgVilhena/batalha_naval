import 'package:batalha_naval/app_theme.dart';
import 'package:batalha_naval/game/battleship.dart';
import 'package:batalha_naval/screens/home_screen.dart';
import 'package:batalha_naval/services/room_service.dart';
import 'package:batalha_naval/widgets/sea_grid.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Joga pela tela do app (Ana) contra um segundo jogador (Bia) que usa a mesma
/// base de dados, como se fosse outro aparelho.
void main() {
  testWidgets('partida completa pela interface, num celular pequeno', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = FakeFirebaseFirestore();
    final bia = RoomService(uid: 'bia', firestore: db);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: HomeScreen(
          service: RoomService(uid: 'ana', firestore: db),
        ),
      ),
    );

    // O indicador de espera gira sem parar, então não dá para usar
    // pumpAndSettle em todas as telas.
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tapOn(Finder finder) async {
      await tester.ensureVisible(finder);
      await settle();
      await tester.tap(finder);
      await settle();
    }

    await tester.enterText(find.byType(TextField).first, 'Ana');
    await tapOn(find.text('Criar sala'));
    expect(find.text('Aguardando o adversário...'), findsOneWidget);
    final code = (await db.collection('rooms').get()).docs.single.id;
    expect(find.text(code), findsOneWidget);

    await bia.joinRoom(code, 'Bia');
    await settle();
    expect(find.text('Posicione sua frota'), findsOneWidget);

    // Posiciona à mão: um navio por linha, na horizontal.
    for (final cell in [0, 8, 16, 24]) {
      await tapOn(find.byKey(ValueKey('cell-$cell')));
    }
    await tester.scrollUntilVisible(
      find.text('Confirmar frota'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tapOn(find.text('Confirmar frota'));
    expect(find.text('Frota confirmada'), findsOneWidget);

    final fleet = Battleship.randomFleet();
    await bia.submitFleet(code, fleet);
    await settle();
    expect(find.text('Sua vez: escolha um alvo'), findsOneWidget);

    Future<void> shoot(int cell) => tapOn(
      find.descendant(
        of: find.byKey(const ValueKey('enemy-sea')),
        matching: find.byKey(ValueKey('cell-$cell')),
      ),
    );

    // Os navios inimigos não aparecem na tela antes de serem atingidos.
    final enemySea = tester.widget<SeaGrid>(
      find.byKey(const ValueKey('enemy-sea')),
    );
    expect(enemySea.showShips, isFalse);

    final water = List.generate(
      cellCount,
      (i) => i,
    ).firstWhere((cell) => Battleship.shipAt(fleet, cell) == null);
    await shoot(water);
    final data = (await db.collection('rooms').doc(code).get()).data()!;
    expect(data['turn'], 2);

    await bia.shoot(code, 0); // acerta o porta-aviões
    await bia.shoot(code, 63); // água
    await settle();

    for (final cell in fleet.expand((s) => s.cells)) {
      await shoot(cell);
    }
    await tester.scrollUntilVisible(
      find.text('Você venceu!'),
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Você venceu!'), findsOneWidget);

    await tapOn(find.text('Jogar de novo'));
    expect(find.text('Posicione sua frota'), findsOneWidget);

    await bia.leave(code);
    await settle();
    expect(find.text('Bia desistiu. Você venceu!'), findsOneWidget);

    await tapOn(find.text('Sair da sala'));
    expect(find.text('Criar sala'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('código inexistente mostra aviso', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          service: RoomService(uid: 'ana', firestore: FakeFirebaseFirestore()),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).last, 'ZZZZ');
    await tester.tap(find.text('Entrar na sala'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('A sala ZZZZ não existe.'), findsOneWidget);
  });
}
