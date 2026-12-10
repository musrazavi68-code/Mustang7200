/// Returns the next player after a Ludo roll with no legal move.
/// A six grants another roll, even when every pawn would overshoot the finish.
int nextLudoTurnAfterNoMove(int currentTurn, int diceRoll) =>
    diceRoll == 6 ? currentTurn : 1 - currentTurn;

/// Returns indexes of pawns that can legally move for [roll].
/// A pawn at home (-1) may leave only on six; a pawn must finish exactly.
List<int> legalLudoPawnIndices(List<int> pawns, int roll, {int finish = 57}) {
  if (roll < 1 || roll > 6) return <int>[];
  return <int>[
    for (var index = 0; index < pawns.length; index++)
      if ((pawns[index] == -1 && roll == 6) ||
          (pawns[index] >= 0 &&
              pawns[index] < finish &&
              pawns[index] + roll <= finish))
        index,
  ];
}

/// Maps a player's progress onto the shared 52-square track.
/// Returns null for home, finished pawns, or illegal/overshooting moves.
int? ludoLandingSquare({
  required int progress,
  required int roll,
  required int startOffset,
  int finish = 57,
  int trackLength = 52,
}) {
  if (roll < 1 || roll > 6 || progress < 0 || progress >= finish) return null;
  final next = progress + roll;
  if (next > finish || next >= 52) return null;
  return (startOffset + next) % trackLength;
}

/// Finds opponent pawns to capture on a non-safe shared track square.
List<int> ludoCaptureTargets({
  required List<int> opponentProgress,
  required int landingSquare,
  required int opponentStartOffset,
  required Set<int> safeSquares,
  int trackLength = 52,
}) {
  if (safeSquares.contains(landingSquare)) return <int>[];
  final targets = <int>[];
  for (var index = 0; index < opponentProgress.length; index++) {
    final progress = opponentProgress[index];
    if (progress < 0 || progress >= 52) continue;
    final square = (opponentStartOffset + progress) % trackLength;
    if (square == landingSquare) targets.add(index);
  }
  return targets;
}
