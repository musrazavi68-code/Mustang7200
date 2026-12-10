/// Returns the next player after a Ludo roll with no legal move.
/// A six grants another roll, even when every pawn would overshoot the finish.
int nextLudoTurnAfterNoMove(int currentTurn, int diceRoll) =>
    diceRoll == 6 ? currentTurn : 1 - currentTurn;
