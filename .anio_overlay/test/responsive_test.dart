import 'package:flutter_test/flutter_test.dart';
import 'package:anio/core/responsive.dart';

void main() {
  group('AnioBreakpoints', () {
    test('classifies compact phones', () {
      expect(AnioBreakpoints.fromWidth(320), AnioLayoutClass.compact);
      expect(AnioBreakpoints.fromWidth(379.9), AnioLayoutClass.compact);
    });

    test('classifies standard and large phones', () {
      expect(AnioBreakpoints.fromWidth(380), AnioLayoutClass.expandedPhone);
      expect(AnioBreakpoints.fromWidth(599), AnioLayoutClass.expandedPhone);
    });

    test('classifies tablets including iPad split widths', () {
      expect(AnioBreakpoints.fromWidth(600), AnioLayoutClass.tablet);
      expect(AnioBreakpoints.fromWidth(1023), AnioLayoutClass.tablet);
    });

    test('classifies desktop and wide foldable expanded layouts', () {
      expect(AnioBreakpoints.fromWidth(1024), AnioLayoutClass.desktop);
      expect(AnioBreakpoints.fromWidth(1400), AnioLayoutClass.desktop);
    });
  });
}
