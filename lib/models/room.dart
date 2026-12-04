import '../game/battleship.dart';

enum RoomStatus {
  /// Sala criada, aguardando o segundo jogador.
  waiting,

  /// Os dois entraram e estão posicionando os navios.
  placing,

  /// Troca de tiros por turnos.
  playing,

  /// Vitória ou desistência.
  finished,
}

class LastShot {
  const LastShot({
    required this.by,
    required this.cell,
    required this.result,
    required this.shipName,
  });

  factory LastShot.fromMap(Map<String, dynamic> map) => LastShot(
    by: (map['by'] as num).toInt(),
    cell: (map['cell'] as num).toInt(),
    result: ShotResult.values.byName(map['result'] as String),
    shipName: map['ship'] as String?,
  );

  final int by;
  final int cell;
  final ShotResult result;

  /// Nome do navio, só quando ele afundou.
  final String? shipName;
}

/// Espelho do documento `rooms/{código}` do Cloud Firestore, que é a única
/// fonte da verdade da partida. Nenhum aparelho guarda um estado próprio.
class Room {
  const Room({
    required this.code,
    required this.status,
    required this.uids,
    required this.names,
    required this.fleets,
    required this.shots,
    required this.turn,
    required this.starter,
    required this.winner,
    required this.endReason,
    required this.leftBy,
    required this.lastShot,
  });

  factory Room.fromMap(String code, Map<String, dynamic> d) {
    List<Ship>? fleet(Object? value) => (value as List?)
        ?.map((e) => Ship.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    List<int> ints(Object? value) =>
        (value as List? ?? const []).map((e) => (e as num).toInt()).toList();

    return Room(
      code: code,
      status: RoomStatus.values.byName(d['status'] as String),
      uids: (d['p1Uid'] as String, d['p2Uid'] as String?),
      names: (d['p1Name'] as String, d['p2Name'] as String?),
      fleets: (fleet(d['fleet1']), fleet(d['fleet2'])),
      shots: (ints(d['shots1']), ints(d['shots2'])),
      turn: (d['turn'] as num).toInt(),
      starter: (d['starter'] as num).toInt(),
      winner: (d['winner'] as num).toInt(),
      endReason: d['endReason'] as String?,
      leftBy: (d['leftBy'] as num).toInt(),
      lastShot: d['lastShot'] == null
          ? null
          : LastShot.fromMap(Map<String, dynamic>.from(d['lastShot'] as Map)),
    );
  }

  final String code;
  final RoomStatus status;
  final (String, String?) uids;
  final (String, String?) names;
  final (List<Ship>?, List<Ship>?) fleets;
  final (List<int>, List<int>) shots;

  /// 1 ou 2: de quem é a vez.
  final int turn;

  /// 1 ou 2: quem começou esta rodada.
  final int starter;

  /// 0 = ninguém ainda.
  final int winner;

  /// 'win' ou 'abandon'.
  final String? endReason;

  /// 0 = ninguém saiu.
  final int leftBy;
  final LastShot? lastShot;

  /// 1 ou 2, ou null se [uid] não participa da sala.
  int? numberOf(String uid) => uid == uids.$1
      ? 1
      : uid == uids.$2
      ? 2
      : null;

  String nameOf(int player) =>
      (player == 1 ? names.$1 : names.$2) ?? 'Adversário';

  List<Ship>? fleetOf(int player) => player == 1 ? fleets.$1 : fleets.$2;

  /// Tiros disparados por [player] (no mar do adversário).
  List<int> shotsBy(int player) => player == 1 ? shots.$1 : shots.$2;
}
