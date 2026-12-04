import 'dart:math';

import 'package:batalha_naval/game/battleship.dart';
import 'package:flutter_test/flutter_test.dart';

/// Frota fixa: cada navio na horizontal, nas linhas 1 a 4, a partir da coluna A.
const fleet = [
  Ship(type: 0, origin: 0, horizontal: true),
  Ship(type: 1, origin: 8, horizontal: true),
  Ship(type: 2, origin: 16, horizontal: true),
  Ship(type: 3, origin: 24, horizontal: true),
];

void main() {
  group('posicionamento', () {
    test('navio ocupa casas na horizontal e na vertical', () {
      expect(const Ship(type: 1, origin: 9, horizontal: true).cells, [
        9,
        10,
        11,
      ]);
      expect(const Ship(type: 1, origin: 9, horizontal: false).cells, [
        9,
        17,
        25,
      ]);
    });

    test('navio não pode sair do mar nem dar a volta na borda', () {
      expect(const Ship(type: 0, origin: 4, horizontal: true).fits, isTrue);
      expect(const Ship(type: 0, origin: 5, horizontal: true).fits, isFalse);
      expect(const Ship(type: 0, origin: 32, horizontal: false).fits, isTrue);
      expect(const Ship(type: 0, origin: 40, horizontal: false).fits, isFalse);
    });

    test('navios não podem se sobrepor', () {
      expect(
        Battleship.canPlace([
          fleet[0],
        ], const Ship(type: 3, origin: 3, horizontal: false)),
        isFalse,
      );
    });

    test('frota incompleta ou repetida é inválida', () {
      expect(Battleship.isValidFleet(fleet), isTrue);
      expect(Battleship.isValidFleet(fleet.sublist(1)), isFalse);
      expect(
        Battleship.isValidFleet([
          ...fleet.sublist(0, 3),
          const Ship(type: 2, origin: 40, horizontal: true),
        ]),
        isFalse,
      );
    });

    test('frota sorteada é sempre válida', () {
      for (var seed = 0; seed < 500; seed++) {
        expect(
          Battleship.isValidFleet(Battleship.randomFleet(Random(seed))),
          isTrue,
        );
      }
    });
  });

  group('tiros', () {
    test('água', () {
      expect(Battleship.shoot(fleet, [], 63).result, ShotResult.miss);
    });

    test('acerto e navio afundado', () {
      expect(Battleship.shoot(fleet, [], 24).result, ShotResult.hit);
      final outcome = Battleship.shoot(fleet, [24], 25);
      expect(outcome.result, ShotResult.sunk);
      expect(outcome.ship!.name, 'Bote');
    });

    test('vitória só quando a frota inteira afunda', () {
      final all = [for (final ship in fleet) ...ship.cells];
      expect(
        Battleship.shoot(fleet, all.sublist(0, 10), all[10]).result,
        ShotResult.hit,
      );
      expect(
        Battleship.shoot(fleet, all.sublist(0, 11), all[11]).result,
        ShotResult.win,
      );
    });
  });

  test('nome das casas', () {
    expect(Battleship.cellName(0), 'A1');
    expect(Battleship.cellName(63), 'H8');
    expect(Battleship.cellName(10), 'C2');
  });
}
