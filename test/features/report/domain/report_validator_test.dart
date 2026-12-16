import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:peta_banjir/features/report/domain/report_validator.dart';

void main() {
  group('ReportValidator', () {
    test('validateDescription menolak kosong, < 10 karakter, dan > 300 karakter', () {
      expect(ReportValidator.validateDescription(''), isNotNull);
      expect(ReportValidator.validateDescription('banjir'), isNotNull);
      expect(ReportValidator.validateDescription('a' * 301), isNotNull);
      expect(
        ReportValidator.validateDescription('Jalan depan pasar tergenang 45 cm.'),
        isNull,
      );
    });

    test('validateWaterLevel memeriksa rentang 1..250 cm', () {
      expect(ReportValidator.validateWaterLevel(0), isNotNull);
      expect(ReportValidator.validateWaterLevel(251), isNotNull);
      expect(ReportValidator.validateWaterLevel(45), isNull);
    });

    test('validatePhotos mewajibkan 1..3 foto', () {
      expect(ReportValidator.validatePhotos(const []), isNotNull);
      expect(
        ReportValidator.validatePhotos([
          File('1.jpg'),
          File('2.jpg'),
          File('3.jpg'),
          File('4.jpg'),
        ]),
        isNotNull,
      );
      expect(ReportValidator.validatePhotos([File('1.jpg')]), isNull);
    });
  });
}
