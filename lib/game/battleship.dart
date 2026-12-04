import 'dart:math';

/// Regras da Batalha Naval, sem dependência de Flutter nem de Firebase.
///
/// O mar é um quadrado 8x8. Cada casa é um número de 0 a 63:
/// casa = linha * 8 + coluna.
const int boardSize = 8;
const int cellCount = boardSize * boardSize;

class ShipType {
  const ShipType(this.name, this.size);

  final String name;
  final int size;
}

/// A frota de cada jogador: um navio de cada tipo, nesta ordem.
const List<ShipType> fleetTypes = [
  ShipType('Porta-aviões', 4),
  ShipType('Cruzador', 3),
  ShipType('Submarino', 3),
  ShipType('Bote', 2),
];

class Ship {
  const Ship({
    required this.type,
    required this.origin,
    required this.horizontal,
  });

  factory Ship.fromMap(Map<String, dynamic> map) => Ship(
    type: (map['type'] as num).toInt(),
    origin: (map['origin'] as num).toInt(),
    horizontal: map['horizontal'] as bool,
  );

  /// Posição do tipo em [fleetTypes].
  final int type;

  /// Casa mais à esquerda (horizontal) ou mais acima (vertical).
  final int origin;
  final bool horizontal;

  String get name => fleetTypes[type].name;
  int get size => fleetTypes[type].size;

  List<int> get cells =>
      List.generate(size, (i) => origin + i * (horizontal ? 1 : boardSize));

  /// Se o navio inteiro está dentro do tabuleiro.
  bool get fits {
    if (origin < 0 || origin >= cellCount) return false;
    final start = horizontal ? origin % boardSize : origin ~/ boardSize;
    return start + size <= boardSize;
  }

  Map<String, dynamic> toMap() => {
    'type': type,
    'origin': origin,
    'horizontal': horizontal,
  };
}

enum ShotResult { miss, hit, sunk, win }

class ShotOutcome {
  const ShotOutcome(this.result, [this.ship]);

  final ShotResult result;
  final Ship? ship;

  bool get isHit => result != ShotResult.miss;
}

class Battleship {
  /// Se [ship] cabe no mar e não sobrepõe outro navio de [fleet].
  /// Um navio do mesmo tipo é ignorado, pois será substituído.
  static bool canPlace(List<Ship> fleet, Ship ship) {
    if (!ship.fits) return false;
    final taken = {
      for (final other in fleet)
        if (other.type != ship.type) ...other.cells,
    };
    return !ship.cells.any(taken.contains);
  }

  /// Frota completa: um navio de cada tipo, dentro do mar e sem sobreposição.
  static bool isValidFleet(List<Ship> fleet) {
    if (fleet.length != fleetTypes.length) return false;
    if (fleet.map((s) => s.type).toSet().length != fleet.length) return false;
    return fleet.every(
      (ship) =>
          ship.type >= 0 &&
          ship.type < fleetTypes.length &&
          canPlace(fleet, ship),
    );
  }

  static List<Ship> randomFleet([Random? random]) {
    final rng = random ?? Random();
    final fleet = <Ship>[];
    while (fleet.length < fleetTypes.length) {
      final ship = Ship(
        type: fleet.length,
        origin: rng.nextInt(cellCount),
        horizontal: rng.nextBool(),
      );
      if (canPlace(fleet, ship)) fleet.add(ship);
    }
    return fleet;
  }

  static Ship? shipAt(List<Ship> fleet, int cell) {
    for (final ship in fleet) {
      if (ship.cells.contains(cell)) return ship;
    }
    return null;
  }

  static bool isSunk(Ship ship, Iterable<int> shots) =>
      ship.cells.every(shots.contains);

  static bool allSunk(List<Ship> fleet, Iterable<int> shots) =>
      fleet.isNotEmpty && fleet.every((ship) => isSunk(ship, shots));

  /// Resultado de um tiro em [cell]. [previousShots] não inclui este tiro.
  static ShotOutcome shoot(
    List<Ship> fleet,
    List<int> previousShots,
    int cell,
  ) {
    final ship = shipAt(fleet, cell);
    if (ship == null) return const ShotOutcome(ShotResult.miss);
    final shots = {...previousShots, cell};
    if (allSunk(fleet, shots)) return ShotOutcome(ShotResult.win, ship);
    if (isSunk(ship, shots)) return ShotOutcome(ShotResult.sunk, ship);
    return ShotOutcome(ShotResult.hit, ship);
  }

  /// Nome da casa para exibição: coluna em letra e linha em número (ex.: C5).
  static String cellName(int cell) =>
      '${String.fromCharCode(65 + cell % boardSize)}${cell ~/ boardSize + 1}';
}
