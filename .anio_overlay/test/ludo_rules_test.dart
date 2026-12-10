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
}
