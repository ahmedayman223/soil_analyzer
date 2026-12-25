import 'package:flutter_test/flutter_test.dart';
import 'package:soil_analyzer/services/final_decision_service.dart';

void main() {
  test('preserves gateway prefix', () {
    expect(
      FinalDecisionService.resolve(
        'predict-camera',
        base: 'https://example.org/v1/',
      ).toString(),
      'https://example.org/v1/predict-camera',
    );
  });
  test('rejects insecure and missing endpoints', () {
    for (final url in [
      '',
      'http://example.org',
      'https://u:p@example.org',
      'https://example.org?key=x',
    ]) {
      expect(
        () => FinalDecisionService.resolve('final-decision', base: url),
        throwsFormatException,
      );
    }
  });
  test('maps valid details without inventing a confidence score', () {
    final result = FinalDecisionService.parseDecision(
      '{"final_message":"Review","details":{"ph":7}}',
    );
    expect(result['details']['ph'], 7);
    expect(result['details'].containsKey('confidence'), isFalse);
  });
  test('rejects a malformed result', () {
    expect(
      () => FinalDecisionService.parseDecision('{"details":null}'),
      throwsFormatException,
    );
  });
}
