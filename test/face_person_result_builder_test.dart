import 'package:app/features/vision/face_person_result_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildFacePersonStatus', () {
    test('returns no detection message when nothing found', () {
      final result = buildFacePersonStatus(faceCount: 0, personDetected: false);
      expect(result, "Yuz veya kisi algilanamadi. Kamerayi daha yakin tutun.");
    });

    test('returns both face and person message', () {
      final result = buildFacePersonStatus(faceCount: 2, personDetected: true);
      expect(result, "2 yuz algilandi. Ayrica kisi varligi dogrulandi.");
    });

    test('returns only face message', () {
      final result = buildFacePersonStatus(faceCount: 1, personDetected: false);
      expect(result, "1 yuz algilandi.");
    });

    test('returns only person message', () {
      final result = buildFacePersonStatus(faceCount: 0, personDetected: true);
      expect(result, "Kisi algilandi.");
    });
  });
}
