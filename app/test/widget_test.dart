import 'package:flutter_test/flutter_test.dart';
import 'package:talaash/data/sample.dart';
import 'package:talaash/models.dart';

void main() {
  test('sample result parses into six sub-scores', () {
    final r = AnalysisResult.fromJson(sampleResult(1, 'Ali Raza', target: 80));
    expect(r.subScores.length, 6);
    expect(r.talentScore, inInclusiveRange(0, 100));
    expect(r.coach.summaryEn, contains('Ali'));
  });
}
