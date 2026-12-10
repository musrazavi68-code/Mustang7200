import 'package:flutter_test/flutter_test.dart';
import '../lib/features/extra/ludo_rules.dart';

void main() {
  group('Ludo no-move turn rule', () {
    test('a six grants the same player another roll', () {
      expect(nextLudoTurnAfterNoMove(0, 6), 0);
      expect(nextLudoTurnAfterNoMove(1, 6), 1);
    });

    test('a non-six passes the turn to the opponent', () {
      expect(nextLudoTurnAfterNoMove(0, 1), 1);
      expect(nextLudoTurnAfterNoMove(1, 5), 0);
    });
  });

  group('Ludo legal movement', () {
    test('only a six releases a pawn from home', () {
      expect(legalLudoPawnIndices([-1, -1, -1, -1], 5), isEmpty);
      expect(legalLudoPawnIndices([-1, -1, -1, -1], 6), [0, 1, 2, 3]);
    });

    test('requires exact finish and rejects overshooting', () {
      expect(legalLudoPawnIndices([54, 55, 56, 57], 1), [0, 1, 2]);
      expect(legalLudoPawnIndices([54, 55, 56, 57], 2), [0, 1]);
      expect(legalLudoPawnIndices([56, 57, -1, 0], 2), isEmpty);
    });

    test('maps a legal move to the shared track', () {
      expect(ludoLandingSquare(progress: 4, roll: 3, startOffset: 0), 7);
      expect(ludoLandingSquare(progress: 51, roll: 1, startOffset: 0), isNull);
      expect(ludoLandingSquare(progress: 56, roll: 2, startOffset: 0), isNull);
    });

    test('captures an opponent only on a non-safe shared square', () {
      expect(ludoCaptureTargets(
        opponentProgress: [5, 8, -1, 57],
        landingSquare: 31,
        opponentStartOffset: 26,
        safeSquares: {0, 8, 13, 21, 26, 34, 39, 47},
      ), [0]);
      expect(ludoCaptureTargets(
        opponentProgress: [5],
        landingSquare: 31,
        opponentStartOffset: 26,
        safeSquares: {31},
      ), isEmpty);
    });

    test('invalid dice values have no legal moves', () {
      expect(legalLudoPawnIndices([0, 3, -1, 56], 0), isEmpty);
      expect(legalLudoPawnIndices([0, 3, -1, 56], 7), isEmpty);
    });
  });
}
